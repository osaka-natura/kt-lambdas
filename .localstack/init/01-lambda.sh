#!/bin/bash

echo "=========================================="
echo "🚀 Iniciando Deploy Lambda 01"
echo "=========================================="
echo ""

# Definir variáveis
LAMBDA_NAME="01-lambda"
LAMBDA_DIR="/docker-entrypoint-initaws.d/lambdas/01"

# Deploy da Lambda
echo "🎯 [1/2] Fazendo Deploy da Lambda 01..."

# Ir para o diretório da lambda
cd ${LAMBDA_DIR}

# Verificar se o arquivo existe
if [ ! -f "index.js" ]; then
    echo "   ❌ Erro: index.js não encontrado!"
    exit 1
fi

echo "   📦 Criando ZIP..."
zip -q -r /tmp/01-lambda.zip .

echo "   🚀 Fazendo upload para LocalStack..."
awslocal lambda create-function \
    --function-name ${LAMBDA_NAME} \
    --runtime nodejs20.x \
    --role arn:aws:iam::000000000000:role/lambda-role \
    --handler index.handler \
    --zip-file fileb:///tmp/01-lambda.zip \
    --timeout 30 \
    --memory-size 256 \
    --description "Lambda 01 - Exemplo" \
    2>/dev/null && echo "   ✅ Lambda criada com sucesso!" || echo "   ℹ️  Lambda já existe"

# Limpar arquivo temporário
rm -f /tmp/01-lambda.zip

echo ""

# Verificar Deploy
echo "📋 [2/2] Verificando Lambda..."
awslocal lambda get-function-configuration \
    --function-name ${LAMBDA_NAME} \
    --query '{Nome:FunctionName,Runtime:Runtime,Handler:Handler,Timeout:Timeout,Memory:MemorySize}' \
    --output table 2>/dev/null && echo "   ✅ Lambda verificada" || echo "   ⚠️  Erro ao verificar"

echo ""
echo "=========================================="
echo "✨ Deploy Concluído!"
echo "=========================================="
echo ""
echo "🎯 Lambda: ${LAMBDA_NAME}"
echo ""