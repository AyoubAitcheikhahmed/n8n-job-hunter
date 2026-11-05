# n8n plus Claude Code, so the pipeline can use Claude's Indeed connector.
FROM docker.n8n.io/n8nio/n8n:2.46.6
USER root
RUN npm install -g @anthropic-ai/claude-code
USER node
