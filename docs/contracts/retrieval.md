# Code retrieval and evaluation

Pin sentence-transformers/all-MiniLM-L6-v2 at c9745ed1d9f207416be6d2e6f8de32d1f16199bf. Use normalized 384-dimensional float vectors with mean pooling, CPU inference and local files only. In Phase 4 stage verified safetensors into a model volume in Docker, disable remote code and outbound inference, and store checksums. Until then lexical search remains available. See the [model card](https://huggingface.co/sentence-transformers/all-MiniLM-L6-v2) and [pinned files](https://huggingface.co/sentence-transformers/all-MiniLM-L6-v2/tree/c9745ed1d9f207416be6d2e6f8de32d1f16199bf).

## Index generation

Tree-sitter walks Python, JS and TS by module, class, method and function. Capture doc comments, signature, imports, parent ID, raw byte hash and inclusive 1-based source range. Treat configuration sections and Markdown headings as boundaries. Mark parse failures, then index safe text by line. Preserve original offsets separately from normalized search text.

Limit each encoded chunk to 240 model tokens including context. Split large classes by method and functions by statements. Split a single oversized statement into token windows with 24-token overlap and keep original spans. Use a short parent signature as context, exclude synthetic prefixes from citations and fetch parent and adjacent children on demand.

Diff normalized path and content hash against the prior commit. Reuse vectors only for identical input bytes, parent context, parser, tokenizer, chunker and model revision. Copy into the new snapshot with new IDs. Recompute changed imports and dependents. Omit deleted paths, rebuild affected edges and retain historical queries on the old snapshot. Build privately, verify counts, then switch one ready generation atomically. Roll back the pointer on regression. Never fuse different revisions. A dimension change requires a separate vector column or table and migration.

## Ranking and grounding

1. Authorize the project and pin the active index and SHA. Apply snapshot, language, path prefix, symbol, file type and visibility filters before ranking in every branch, including graph expansion.
2. Use PostgreSQL simple FTS with GIN. Split snake and camel case, preserve exact names, weight names and paths above body. Fetch up to 200 candidates by ts_rank_cd. For BM25 rerank this pool in the worker using term frequency f, document length L, filtered corpus size N, document frequency df and average length A. Sum ln(1+(N-df+0.5)/(df+0.5)) × 2.2f/(f+1.2×(0.25+0.75L/A)) over distinct terms. Cache statistics by filter and generation. Return top 50. Skip empty corpora.
3. Embed the question locally with the same revision. Take the nearest 50 by pgvector cosine distance. If disabled, mark lexical-only mode. Fuse by chunk ID with sum of 1/(60+rank) using 1-based ranks. Missing lists contribute zero. Break ties by path, line and chunk ID.
4. Benchmark cross-encoder/ms-marco-MiniLM-L-6-v2 locally on the best 20. Keep disabled unless nDCG@10 rises by at least 0.03 with at most 300 ms added p95 on the target laptop. Expand one hop to definitions, callers, imports, tests and parent context, up to two neighbors per seed. Deduplicate spans. Keep at most eight spans and 3,000 generation tokens.
5. Resolve each claim to returned evidence IDs, re-read immutable bytes and verify authorization, commit, path, hash, bounds and quote. Discard invalid claims and abstain if nothing remains. Store rank components, chosen IDs, generation and elapsed time. Never let a prompt choose its own evidence.

## Evaluation fixture

Version a JSONL set of 40 questions across the two demo repositories. Include ten exact symbols, ten paraphrases, ten cross-file questions, five deleted or renamed symbols and five unanswerable questions. Each record holds fixture, SHA, query, expected path and span sets, relevance grades 0–3 and abstain flag. Freeze a held-out half before tuning. Compare lexical, dense, fused and reranked runs on the same hardware. Require recall@5 of at least 0.80 on answerable cases, no fabricated citations, complete abstention on unsupported cases and no cross-revision results. Publish MRR, nDCG@10 and p95 by run.
