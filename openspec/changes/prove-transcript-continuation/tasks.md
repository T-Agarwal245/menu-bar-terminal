## 1. Implementation and verification

- [ ] 1.1 Create saved-output fixtures with colors, resizing, multiline output, and representable full-screen output; verify offline reconstruction preserves readable output.
- [ ] 1.2 Implement historical-effect suppression; verify clipboard controls, queries, and requests cannot affect a new shell or external state.
- [ ] 1.3 Compose chunked history above a real fresh prompt; verify selection and copy across the boundary, resize, and startup-output separation.
- [ ] 1.4 Exercise progressively larger fixture histories with incremental loading; record memory and latency and verify memory does not grow with the entire transcript.
- [ ] 1.5 Document the adapter compatibility result and reusable boundary; verify every acceptance fixture passes before enabling dependent storage/history implementation.
