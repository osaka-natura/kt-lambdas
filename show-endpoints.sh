#!/bin/bash

# Script para exibir os endpoints das lambdas a qualquer momento
# Uso: ./show-endpoints.sh

echo ""
echo "=========================================="
echo "📋 ENDPOINTS DAS LAMBDAS"
echo "=========================================="
echo ""

# Verificar se o container está rodando
if ! docker ps | grep -q localstack-main; then
    echo "❌ Container LocalStack não está rodando!"
    echo "   Execute: docker compose up -d"
    exit 1
fi

# Buscar IDs das APIs
echo "🚀 Lambda 04 - REST API com Fastify"
echo "----------------------------------------"
API_04_ID=$(docker exec localstack-main awslocal apigateway get-rest-apis --query "items[?name=='lambda-04-api'].id" --output text 2>/dev/null)

if [ ! -z "$API_04_ID" ] && [ "$API_04_ID" != "None" ]; then
    echo "✅ API ID: ${API_04_ID}"
    echo ""
    echo "Endpoints:"
    echo "  GET  http://localhost:4566/restapis/${API_04_ID}/prod/_user_request_/"
    echo "  GET  http://localhost:4566/restapis/${API_04_ID}/prod/_user_request_/health"
    echo ""
    echo "Teste:"
    echo "  curl http://localhost:4566/restapis/${API_04_ID}/prod/_user_request_/"
else
    echo "⚠️  Lambda 04 não encontrada"
fi

echo ""
echo "🚀 Lambda 05 - DynamoDB Integration"
echo "----------------------------------------"
API_05_ID=$(docker exec localstack-main awslocal apigateway get-rest-apis --query "items[?name=='lambda-05-api'].id" --output text 2>/dev/null)

if [ ! -z "$API_05_ID" ] && [ "$API_05_ID" != "None" ]; then
    echo "✅ API ID: ${API_05_ID}"
    echo ""
    echo "Endpoints:"
    echo "  GET  http://localhost:4566/restapis/${API_05_ID}/prod/_user_request_/items"
    echo "  POST http://localhost:4566/restapis/${API_05_ID}/prod/_user_request_/items"
    echo "  GET  http://localhost:4566/restapis/${API_05_ID}/prod/_user_request_/health"
    echo ""
    echo "Teste GET:"
    echo "  curl http://localhost:4566/restapis/${API_05_ID}/prod/_user_request_/items"
    echo ""
    echo "Teste POST:"
    echo "  curl -X POST http://localhost:4566/restapis/${API_05_ID}/prod/_user_request_/items \\"
    echo "    -H 'Content-Type: application/json' \\"
    echo "    -d '{\"code\": 1, \"name\": \"Produto Natura\"}'"
else
    echo "⚠️  Lambda 05 não encontrada"
fi

echo ""
echo "=========================================="

echo ""
