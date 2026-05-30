FROM nginx:alpine

# Copy the static site into nginx's web root
COPY index.html /usr/share/nginx/html/index.html

# Copy custom nginx config for Cloud Run (listens on PORT env var)
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Cloud Run injects PORT env; use shell-form CMD to expand it
ENV PORT=8080
EXPOSE 8080

CMD ["nginx", "-g", "daemon off;"]
