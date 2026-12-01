## Using cbbackupmgr (Standard / Enterprise)

1.Inspect the backup archive:Check the available repository names and backup timestamps inside your archive directory:Bash/opt/couchbase/bin/cbbackupmgr info --archive /path/to/archive

2.Verify or create target buckets:Ensure the destination buckets exist on the target cluster, or append --auto-create-buckets to the restore command in the next step if your user has cluster admin privileges.

3.Run the restore:Execute cbbackupmgr restore pointing to your archive, repository name, and target cluster node:

Bash/opt/couchbase/bin/cbbackupmgr restore \
  --archive /path/to/archive \
  --repo my-repo \
  --cluster http://127.0.0.1:8091 \
  --username Administrator \
  --password 'your-password' \
  --auto-create-buckets
  
4.Rebuild Global Secondary Indexes (GSIs):cbbackupmgr restores GSI definitions in an unbuilt state. 

Open the Couchbase Web Console (Indexes tab) or run BUILD INDEX via cbq to activate them.
