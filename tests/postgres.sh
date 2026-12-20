#!/usr/bin/env bash
set -Eeuo pipefail; trap 'echo "FAILED at line $LINENO: $BASH_COMMAND" >&2' ERR
cd "$(dirname "$0")/.."
unset PGHOSTADDR PGSERVICE PGSERVICEFILE PGDATABASE PGOPTIONS PGPASSWORD
export PGHOST=$(mktemp -d /tmp/twin.XXXXXXXX) PGPORT=55123 PGUSER=review
export HOME="$PGHOST" TERM=xterm XDG_CONFIG_HOME="$PGHOST/config" SUPATWIN_DUMPS="$PGHOST/Test dumps"
cleanup() {
  if [ "$?" != 0 ]; then
    tail -12 "$HOME/output" "$SUPATWIN_DUMPS"/*/run_* 2>/dev/null || :
  fi
  pg_ctl -D "$PGHOST/data" -m immediate stop >/dev/null || :
  rm -rf "${PGHOST:?}"
}
trap cleanup EXIT
initdb -D "$PGHOST/data" -U review -A trust --locale=C -E UTF8 >/dev/null
pg_ctl -D "$PGHOST/data" -l "$PGHOST/server.log" -o "-k $PGHOST -h '' -p $PGPORT" start
createdb src
createdb dst
sql() { psql -X -v ON_ERROR_STOP=1 -Atq -d "$1" -c "$2"; }
sql src 'CREATE ROLE reader_a; CREATE ROLE "reader b";
  CREATE SCHEMA auth; CREATE TABLE auth.users(id serial, extra text);
  INSERT INTO auth.users(extra) VALUES ($$original$$);
  CREATE SCHEMA storage; CREATE TABLE storage.buckets(id int); INSERT INTO storage.buckets VALUES(99);
  CREATE TABLE storage.buckets_analytics(id int PRIMARY KEY);
  INSERT INTO storage.buckets_analytics VALUES(17);
  CREATE TABLE storage.new_feature(id int);
  CREATE TABLE demo(id int); INSERT INTO demo VALUES(123);
  CREATE POLICY sample ON demo TO reader_a, "reader b" USING (true) WITH CHECK (true);
  GRANT SELECT ON demo TO reader_a;'
sql dst 'CREATE SCHEMA auth; CREATE TABLE auth.users(id serial);
  CREATE SCHEMA storage; CREATE TABLE storage.buckets(id int); CREATE TABLE old(id int);
  CREATE TABLE storage.buckets_analytics(id int PRIMARY KEY);
  CREATE TABLE storage.iceberg_namespaces(id int PRIMARY KEY, bucket int REFERENCES storage.buckets_analytics);
  CREATE TABLE storage.iceberg_tables(id int REFERENCES storage.iceberg_namespaces);
  CREATE TABLE storage.unrelated(id int); INSERT INTO storage.unrelated VALUES(12);'
mkdir "$HOME/mock"
cat > "$HOME/mock/gum" <<'MOCK'
#!/usr/bin/env bash
case "$1" in
  choose) case "$*" in
    *"New dump"*) echo "$MODE" ;;
    *"Choose a dump"*) echo "$SUPATWIN_DUMPS"/sample_* ;;
    *"Save "*) echo temp ;;
    *) echo new ;;
  esac ;;
  input) case "$*" in
    *Host*) echo "$PGHOST" ;;
    *Port*) echo "$PGPORT" ;;
    *Database*)
      if [ "$MODE" = new ] && [ ! -f "$HOME/selected" ]; then touch "$HOME/selected"; echo src
      else echo dst; fi ;;
    *"DB user"*) echo review ;;
    *) echo sample ;;
  esac ;;
  style) echo "${!#}" ;;
  confirm) [ "${DENY:-}" != yes ] ;;
esac
MOCK
chmod +x "$HOME/mock/gum"
export PATH="$HOME/mock:$PATH" MODE=new
./supatwin > "$HOME/output" 2>&1
test "$(sql dst "SELECT to_regclass('old') IS NULL, demo.id, users.id, buckets.id FROM demo,auth.users,storage.buckets")" = 't|123|1|99'
grep -F 'column(s) extra' "$SUPATWIN_DUMPS"/*/run_*
grep -F 'skipped: storage.new_feature' "$SUPATWIN_DUMPS"/*/run_*
test "$(sql dst 'SELECT last_value FROM auth.users_id_seq')" = 1
test "$(sql dst 'SELECT id FROM storage.buckets_analytics')" = 17
test "$(sql dst 'SELECT id FROM storage.unrelated')" = 12
dropdb src
sql dst 'DROP TABLE demo; DROP ROLE reader_a, "reader b"; CREATE TABLE sentinel(id int);'
export MODE=existing
mkdir "$SUPATWIN_DUMPS/incomplete"
touch "$SUPATWIN_DUMPS/incomplete/db.dump.part"
sql dst 'INSERT INTO storage.iceberg_namespaces VALUES (4,17)'
if ./supatwin > "$HOME/output" 2>&1; then exit 1; fi
grep -q 'Refusing to truncate nonempty target-only table storage.iceberg_namespaces' "$SUPATWIN_DUMPS"/*/run_*
test "$(sql dst "SELECT to_regclass('sentinel'),id FROM storage.iceberg_namespaces")" = 'sentinel|4'
sql dst 'DELETE FROM storage.iceberg_namespaces'
./supatwin > "$HOME/output" 2>&1
test "$(sql dst "SELECT count(*) FROM pg_roles WHERE rolname LIKE 'reader%' AND NOT rolcanlogin")" = 2
test "$(sql dst "SELECT has_table_privilege('reader_a','demo','SELECT'),has_table_privilege('reader_a','demo','TRUNCATE')")" = 't|f'
sql dst 'CREATE TABLE sentinel(id int); UPDATE auth.users SET id=42;
 CREATE FUNCTION auth.block_it() RETURNS event_trigger LANGUAGE plpgsql AS $$BEGIN RAISE EXCEPTION '\''test failure'\''; END$$;
 CREATE EVENT TRIGGER stop_create ON ddl_command_start WHEN TAG IN ('\''CREATE TABLE'\'') EXECUTE FUNCTION auth.block_it();'
if ./supatwin > "$HOME/output" 2>&1; then exit 1; fi
grep -q 'test failure' "$SUPATWIN_DUMPS"/*/run_*
test "$(sql dst "SELECT to_regclass('sentinel'),id FROM auth.users")" = 'sentinel|42'
sql dst 'DROP EVENT TRIGGER stop_create'
hold() { PGAPPNAME=blocker psql -X -q -d dst -c "$1" >/dev/null 2>&1 & sleep 1; }
release() { sql dst "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE application_name = 'blocker'" >/dev/null; wait || :; }
hold 'SELECT pg_advisory_lock(7365727061747769), pg_sleep(30)'
if ./supatwin > "$HOME/output" 2>&1; then exit 1; fi
grep -q 'Another SupaTwin clone is running' "$SUPATWIN_DUMPS"/*/run_*
release
hold 'BEGIN; LOCK TABLE sentinel; SELECT pg_sleep(30)'
if ./supatwin > "$HOME/output" 2>&1; then exit 1; fi
grep -q '| blocker |' "$SUPATWIN_DUMPS"/*/run_*
release
test "$(sql dst "SELECT to_regclass('sentinel'),id FROM auth.users")" = 'sentinel|42'
python3 tests/cancel.py
test "$(sql dst "SELECT to_regclass('sentinel'),id FROM auth.users")" = 'sentinel|42'
echo "PostgreSQL clone, reimport, policy, grant, rollback, lock and cancellation checks passed"
