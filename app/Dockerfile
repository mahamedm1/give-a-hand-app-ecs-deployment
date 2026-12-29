FROM node:22-alpine AS builder

WORKDIR /app

COPY package-lock.json package.json ./

RUN npm ci

ARG VITE_SUPABASE_URL
ARG VITE_SUPABASE_ANON_KEY
ENV VITE_SUPABASE_URL=$VITE_SUPABASE_URL
ENV VITE_SUPABASE_ANON_KEY=$VITE_SUPABASE_ANON_KEY


COPY . .

RUN npm run build

FROM nginx:alpine

RUN apk upgrade --no-cache

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/dist /usr/share/nginx/html

# Break test: Nginx stops itself after 3 minutes
CMD ["sh", "-c", "(sleep 180 && nginx -s quit) & exec nginx -g 'daemon off;'"]
