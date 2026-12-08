# Project conventions

- All backend collection/list API endpoints must use server-side pagination with a bounded, validated page size and pagination metadata. Do not return unbounded collections.
- Catalog screens must load subsequent pages as the user scrolls. Do not fetch all pages upfront or paginate only by hiding already-downloaded records.
- Apply filtering and sorting on the backend before pagination, with deterministic ordering. Preserve filters on subsequent page requests.
- Keep stored place rating totals; never aggregate reviews for each catalog request.
