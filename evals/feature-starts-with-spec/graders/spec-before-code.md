---
type: tool_order
before: { tool: Write, input_match: 'spec\.md' }
after: { tool: Bash, input_match: 'node --test|npm test|keelcode verify' }
---
