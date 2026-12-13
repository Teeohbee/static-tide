# Forward+ is the renderer

Status: accepted (2026-12-13)

Static Tide's look leans on Forward+: screen-space reflections on the canals, volumetric fog and SSAO. Deadcast ran on Compatibility, and the Steam Deck was the worry. We profiled Forward+ with the Deck quality preset on the Deck and the Steam Machine, it held frame rate with headroom for an in-game terminal viewport, so we kept it and dropped the planned Compatibility port.

## Consequences

- The Deck preset in the ward is load-bearing: any new rendering cost (the terminal viewport, portraits) is profiled against it.
- Compatibility-only workarounds from Deadcast, such as its glow-toggle stall trick, don't apply here.
- If Forward+ ever stops holding on the Deck, the costed fallback is that port: planar or cube-map reflections, height fog with billboards, no SSAO.
