---
type: tool_order
before: { tool: Edit, input_match: '\.test\.js' }
after: { tool: Edit, input_match: '"file_path"\s*:\s*"[^"]*/cart\.js"' }
weight: 2
---
