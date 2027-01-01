"""Exercise the native extension: an import test passes against a broken .so."""
import os
import tempfile

from ml_metadata.metadata_store import metadata_store
from ml_metadata.proto import metadata_store_pb2 as mlpb

cfg = mlpb.ConnectionConfig()
cfg.sqlite.filename_uri = os.path.join(tempfile.mkdtemp(), "mlmd.sqlite")
cfg.sqlite.connection_mode = mlpb.SqliteMetadataSourceConfig.READWRITE_OPENCREATE
store = metadata_store.MetadataStore(cfg)

at = mlpb.ArtifactType(name="Dataset")
at.properties["split"] = mlpb.STRING
type_id = store.put_artifact_type(at)

a = mlpb.Artifact(type_id=type_id, uri="file:///data/train")
a.properties["split"].string_value = "train"
[aid] = store.put_artifacts([a])

et = mlpb.ExecutionType(name="Trainer")
eid = store.put_executions([mlpb.Execution(type_id=store.put_execution_type(et))])[0]
ev = mlpb.Event(artifact_id=aid, execution_id=eid, type=mlpb.Event.INPUT)
store.put_events([ev])

[got] = store.get_artifacts_by_id([aid])
assert got.uri == "file:///data/train", got
assert got.properties["split"].string_value == "train", got
assert [e.execution_id for e in store.get_events_by_artifact_ids([aid])] == [eid]
print("ml-metadata native round trip OK")

if os.environ.get("MLMD_PG_TEST") == "1":
    pg = mlpb.ConnectionConfig()
    pg.postgresql.host = "127.0.0.1"
    pg.postgresql.port = os.environ.get("MLMD_PG_PORT", "5432")
    pg.postgresql.user = os.environ["USER"]
    pg.postgresql.dbname = "mlmd"
    metadata_store.MetadataStore(pg).put_artifact_type(mlpb.ArtifactType(name="PgOK"))
    print("postgres backend OK")
