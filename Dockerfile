FROM node:22-slim

WORKDIR /app

COPY server.js index.html styles.css app.js bluetooth.js ./

ENV NODE_ENV=production

EXPOSE 8080

CMD ["node", "server.js"]
