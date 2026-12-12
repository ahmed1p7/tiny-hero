FROM node:20-alpine

WORKDIR /app

# Install production deps first for better layer caching
COPY package.json package-lock.json ./
RUN npm install --omit=dev

COPY relay.js ./

# App-level ping/pong keeps idle connections alive behind proxies
ENV NODE_ENV=production
EXPOSE 8080

CMD ["node", "relay.js"]
