#!/bin/bash

echo "=========================================="
echo "🚀 Iniciando Deploy Lambda 03 com SQS Trigger"
echo "=========================================="
echo ""

# Definir variáveis
QUEUE_NAME="lambda-03-queue"
LAMBDA_NAME="03-lambda"
LAMBDA_DIR="/docker-entrypoint-initaws.d/lambdas/03"

# Criar Fila SQS
echo "📮 [1/4] Criando Fila SQS..."
QUEUE_URL=$(awslocal sqs create-queue --queue-name ${QUEUE_NAME} --output text --query 'QueueUrl' 2>/dev/null)

if [ $? -eq 0 ]; then
    echo "   ✅ Fila criada: ${QUEUE_NAME}"
    echo "   📍 URL: ${QUEUE_URL}"
else
    QUEUE_URL=$(awslocal sqs get-queue-url --queue-name ${QUEUE_NAME} --output text --query 'QueueUrl' 2>/dev/null)
    echo "   ℹ️  Fila já existe"
    echo "   📍 URL: ${QUEUE_URL}"
fi

# Obter ARN da fila
QUEUE_ARN=$(awslocal sqs get-queue-attributes --queue-url ${QUEUE_URL} --attribute-names QueueArn --output text --query 'Attributes.QueueArn')

echo ""

# Deploy da Lambda
echo "🎯 [2/4] Fazendo Deploy da Lambda 03..."

# Ir para o diretório da lambda
cd ${LAMBDA_DIR}

# Verificar se o arquivo existe
if [ ! -f "index.js" ]; then
    echo "   ❌ Erro: index.js não encontrado!"
    exit 1
fi

echo "   📦 Criando ZIP..."
zip -q -r /tmp/03-lambda.zip .

echo "   🚀 Fazendo upload para LocalStack..."
awslocal lambda create-function \
    --function-name ${LAMBDA_NAME} \
    --runtime nodejs20.x \
    --role arn:aws:iam::000000000000:role/lambda-role \
    --handler index.handler \
    --zip-file fileb:///tmp/03-lambda.zip \
    --timeout 30 \
    --memory-size 256 \
    --description "Lambda 03 - SQS Trigger Example" \
    2>/dev/null && echo "   ✅ Lambda criada com sucesso!" || echo "   ℹ️  Lambda já existe"

# Limpar arquivo temporário
rm -f /tmp/03-lambda.zip

echo ""

# Configurar Event Source Mapping (Trigger)
echo "🔔 [3/4] Configurando SQS Trigger..."

awslocal lambda create-event-source-mapping \
    --function-name ${LAMBDA_NAME} \
    --event-source-arn ${QUEUE_ARN} \
    --batch-size 10 \
    --maximum-batching-window-in-seconds 0 \
    --enabled \
    2>/dev/null && echo "   ✅ Trigger configurado" || echo "   ℹ️  Trigger já existe"

echo ""

# Verificar Deploy
echo "📋 [4/4] Verificando Lambda..."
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
echo "📮 Fila: ${QUEUE_NAME}"
echo "📍 Queue URL: ${QUEUE_URL}"
echo ""
echo "Para testar, envie uma mensagem:"
echo "  awslocal sqs send-message --queue-url ${QUEUE_URL} --message-body \"Hello from SQS!\""
echo ""
echo "Para ver os logs:"
echo "  awslocal logs tail /aws/lambda/${LAMBDA_NAME} --follow"
echo ""
