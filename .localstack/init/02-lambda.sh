#!/bin/bash

echo "=========================================="
echo "🚀 Iniciando Deploy Lambda 02 com S3 Trigger"
echo "=========================================="
echo ""

# Definir variáveis
BUCKET_NAME="lambda-02-bucket"
LAMBDA_NAME="02-lambda"
LAMBDA_DIR="/docker-entrypoint-initaws.d/lambdas/02"

# Criar Bucket S3
echo "📦 [1/4] Criando Bucket S3..."
awslocal s3 mb s3://${BUCKET_NAME} 2>/dev/null && echo "   ✅ Bucket criado: ${BUCKET_NAME}" || echo "   ℹ️  Bucket já existe"

echo ""

# Deploy da Lambda
echo "🎯 [2/4] Fazendo Deploy da Lambda 02..."

# Ir para o diretório da lambda
cd ${LAMBDA_DIR}

# Verificar se o arquivo existe
if [ ! -f "index.js" ]; then
    echo "   ❌ Erro: index.js não encontrado!"
    exit 1
fi

echo "   📦 Criando ZIP..."
zip -q -r /tmp/02-lambda.zip .

echo "   🚀 Fazendo upload para LocalStack..."
awslocal lambda create-function \
    --function-name ${LAMBDA_NAME} \
    --runtime nodejs20.x \
    --role arn:aws:iam::000000000000:role/lambda-role \
    --handler index.handler \
    --zip-file fileb:///tmp/02-lambda.zip \
    --timeout 30 \
    --memory-size 256 \
    --description "Lambda 02 - S3 Trigger Example" \
    --environment Variables="{AWS_REGION=us-east-1}" \
    2>/dev/null && echo "   ✅ Lambda criada com sucesso!" || echo "   ℹ️  Lambda já existe"

# Limpar arquivo temporário
rm -f /tmp/02-lambda.zip

echo ""

# Configurar permissão para S3 invocar a Lambda
echo "🔐 [3/4] Configurando Permissões..."
awslocal lambda add-permission \
    --function-name ${LAMBDA_NAME} \
    --statement-id s3-trigger-permission \
    --action lambda:InvokeFunction \
    --principal s3.amazonaws.com \
    --source-arn arn:aws:s3:::${BUCKET_NAME} \
    2>/dev/null && echo "   ✅ Permissão configurada" || echo "   ℹ️  Permissão já existe"

echo ""

# Configurar Trigger do S3
echo "🔔 [4/4] Configurando S3 Trigger..."

# Obter ARN da Lambda
LAMBDA_ARN=$(awslocal lambda get-function --function-name ${LAMBDA_NAME} --query 'Configuration.FunctionArn' --output text)

# Criar configuração de notificação
cat > /tmp/notification.json <<EOF
{
  "LambdaFunctionConfigurations": [
    {
      "Id": "s3-lambda-trigger",
      "LambdaFunctionArn": "${LAMBDA_ARN}",
      "Events": ["s3:ObjectCreated:*"]
    }
  ]
}
EOF

awslocal s3api put-bucket-notification-configuration \
    --bucket ${BUCKET_NAME} \
    --notification-configuration file:///tmp/notification.json \
    2>/dev/null && echo "   ✅ Trigger configurado" || echo "   ⚠️  Erro ao configurar trigger"

# Limpar arquivo temporário
rm -f /tmp/notification.json

echo ""

# Verificar Deploy
echo "📋 Verificando Lambda..."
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
echo "📦 Bucket: ${BUCKET_NAME}"
echo ""
echo "Para testar, faça upload de um arquivo:"
echo "  awslocal s3 cp test.txt s3://${BUCKET_NAME}/"
echo ""
echo "Para ver os logs:"
echo "  awslocal logs tail /aws/lambda/${LAMBDA_NAME} --follow"
echo ""
