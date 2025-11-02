FROM node:18-alpine AS builder

WORKDIR /app

# Copy package files
COPY package*.json ./

# Install dependencies
RUN npm ci --only=production

# Copy application code
COPY . .

# Production stage
FROM node:18-alpine

WORKDIR /app

# Copy dependencies and application
COPY --from=builder /app .

# Expose port
EXPOSE 3000

# Run the application
CMD ["node", "index.js"]
