# Atlas Relationships

Generated: 2026-12-02T22:59:06.409Z

Count: 6

## Filters

- From: any
- To: any
- Type: any

## Relationships

- Atlas Repository (obj_atlas_repo) --SUPPORTS--> Hermes (obj_hermes) [asserted, confidence 0.3]
  - Path: atlas/relationships/atlas-supports-hermes.json
- Proofyard (obj_proofyard) --SUPPORTED_BY--> Atlas Repository (obj_atlas_repo) [asserted, confidence 0.3]
  - Path: atlas/relationships/obj-proofyard-supported-by-obj-atlas-repo.json
  - Tags: proofyard, atlas
- Ops Clarity Sprint (obj_ops_clarity_sprint) --CONSUMES--> Atlas Repository (obj_atlas_repo) [verified, confidence 1]
  - Path: atlas/relationships/obj_ops_clarity_sprint-consumes-obj_atlas_repo.json
  - Tags: knowledge, sentra, atlas
- Ops Clarity Sprint (obj_ops_clarity_sprint) --SURFACES--> Sentra Atlas Path Report (obj_sentra_atlas_path_report) [asserted, confidence 0.5]
  - Path: atlas/relationships/obj_ops_clarity_sprint-surfaces-obj_sentra_atlas_path_report.json
  - Tags: sentra, atlas, path-report
- Proofyard (obj_proofyard) --INFORMS--> Ops Clarity Sprint (obj_ops_clarity_sprint) [asserted, confidence 0.4]
  - Path: atlas/relationships/obj_proofyard-informs-obj_ops_clarity_sprint.json
  - Tags: knowledge, proofyard, sentra
- Sentra Atlas Path Report (obj_sentra_atlas_path_report) --QUERIED_BY--> Sentra Memory Graph Query (obj_sentra_memory_graph_query) [asserted, confidence 0.4]
  - Path: atlas/relationships/obj_sentra_atlas_path_report-queried_by-obj_sentra_memory_graph_query.json
  - Tags: sentra, atlas, memory-graph, query
