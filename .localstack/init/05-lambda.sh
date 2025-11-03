#!/bin/bash

echo "=========================================="
echo "🚀 Iniciando Deploy Lambda 05 com DynamoDB"
echo "=========================================="
echo ""

# Definir variáveis
LAMBDA_NAME="05-lambda"
LAMBDA_DIR="/docker-entrypoint-initaws.d/lambdas/05"
API_NAME="lambda-05-api"
TABLE_NAME="items-table"
REGION="us-east-1"

# Criar Tabela DynamoDB
echo "💾 [1/8] Criando Tabela DynamoDB..."

awslocal dynamodb create-table \
    --table-name ${TABLE_NAME} \
    --attribute-definitions AttributeName=code,AttributeType=N \
    --key-schema AttributeName=code,KeyType=HASH \
    --billing-mode PAY_PER_REQUEST \
    2>/dev/null && echo "   ✅ Tabela criada: ${TABLE_NAME}" || echo "   ℹ️  Tabela já existe"

echo ""

# Instalar dependências
echo "🎯 [2/8] Instalando Dependências..."

cd /docker-entrypoint-initaws.d

if [ ! -f "package.json" ]; then
    echo "   ❌ Erro: package.json não encontrado!"
    exit 1
fi

echo "   📥 Executando npm install..."
npm install --silent --no-progress 2>/dev/null && echo "   ✅ Dependências instaladas" || echo "   ℹ️  Erro ao instalar dependências"

echo ""

# Deploy da Lambda
echo "🎯 [3/8] Fazendo Deploy da Lambda 05..."

# Ir para o diretório temporário
cd /tmp
rm -rf lambda-05-build
mkdir -p lambda-05-build

# Copiar arquivos da lambda
cp -r ${LAMBDA_DIR}/* lambda-05-build/

# Copiar node_modules
if [ -d "/docker-entrypoint-initaws.d/node_modules" ]; then
    cp -r /docker-entrypoint-initaws.d/node_modules lambda-05-build/
    echo "   ✅ node_modules copiado"
else
    echo "   ⚠️  node_modules não encontrado"
fi

# Criar ZIP
cd lambda-05-build
echo "   📦 Criando ZIP com dependências..."
zip -q -r /tmp/05-lambda.zip .

echo "   🚀 Fazendo upload para LocalStack..."
awslocal lambda create-function \
    --function-name ${LAMBDA_NAME} \
    --runtime nodejs20.x \
    --role arn:aws:iam::000000000000:role/lambda-role \
    --handler index.handler \
    --zip-file fileb:///tmp/05-lambda.zip \
    --timeout 30 \
    --memory-size 256 \
    --description "Lambda 05 - DynamoDB Integration" \
    --environment Variables="{TABLE_NAME=${TABLE_NAME}}" \
    2>/dev/null && echo "   ✅ Lambda criada com sucesso!" || echo "   ℹ️  Lambda já existe"

# Limpar arquivos temporários
rm -f /tmp/05-lambda.zip
rm -rf /tmp/lambda-05-build

echo ""

# Obter ARN da Lambda
LAMBDA_ARN=$(awslocal lambda get-function --function-name ${LAMBDA_NAME} --query 'Configuration.FunctionArn' --output text)
echo "   📍 Lambda ARN: ${LAMBDA_ARN}"

echo ""

# Criar API Gateway
echo "🌐 [4/8] Criando API Gateway..."

API_ID=$(awslocal apigateway create-rest-api \
    --name ${API_NAME} \
    --description "REST API for Lambda 05 - DynamoDB" \
    --query 'id' \
    --output text 2>/dev/null)

if [ $? -eq 0 ]; then
    echo "   ✅ API Gateway criada"
    echo "   📍 API ID: ${API_ID}"
else
    # Tentar obter API existente
    API_ID=$(awslocal apigateway get-rest-apis --query "items[?name=='${API_NAME}'].id" --output text)
    echo "   ℹ️  API Gateway já existe"
    echo "   📍 API ID: ${API_ID}"
fi

echo ""

# Obter root resource ID
ROOT_RESOURCE_ID=$(awslocal apigateway get-resources \
    --rest-api-id ${API_ID} \
    --query 'items[?path==`/`].id' \
    --output text)

echo "🔧 [5/8] Configurando Recursos e Métodos..."

# Criar método ANY no root
awslocal apigateway put-method \
    --rest-api-id ${API_ID} \
    --resource-id ${ROOT_RESOURCE_ID} \
    --http-method ANY \
    --authorization-type NONE \
    2>/dev/null && echo "   ✅ Método ANY criado no /" || echo "   ℹ️  Método já existe"

# Criar integração com Lambda
awslocal apigateway put-integration \
    --rest-api-id ${API_ID} \
    --resource-id ${ROOT_RESOURCE_ID} \
    --http-method ANY \
    --type AWS_PROXY \
    --integration-http-method POST \
    --uri "arn:aws:apigateway:${REGION}:lambda:path/2015-03-31/functions/${LAMBDA_ARN}/invocations" \
    2>/dev/null && echo "   ✅ Integração configurada no /" || echo "   ℹ️  Integração já existe"

# Criar resource {proxy+} para rotas dinâmicas
PROXY_RESOURCE_ID=$(awslocal apigateway create-resource \
    --rest-api-id ${API_ID} \
    --parent-id ${ROOT_RESOURCE_ID} \
    --path-part '{proxy+}' \
    --query 'id' \
    --output text 2>/dev/null)

if [ $? -eq 0 ]; then
    echo "   ✅ Resource {proxy+} criado"
else
    PROXY_RESOURCE_ID=$(awslocal apigateway get-resources \
        --rest-api-id ${API_ID} \
        --query "items[?pathPart=='{proxy+}'].id" \
        --output text)
    echo "   ℹ️  Resource {proxy+} já existe"
fi

# Criar método ANY no {proxy+}
awslocal apigateway put-method \
    --rest-api-id ${API_ID} \
    --resource-id ${PROXY_RESOURCE_ID} \
    --http-method ANY \
    --authorization-type NONE \
    --request-parameters method.request.path.proxy=true \
    2>/dev/null && echo "   ✅ Método ANY criado no {proxy+}" || echo "   ℹ️  Método já existe"

# Criar integração com Lambda no {proxy+}
awslocal apigateway put-integration \
    --rest-api-id ${API_ID} \
    --resource-id ${PROXY_RESOURCE_ID} \
    --http-method ANY \
    --type AWS_PROXY \
    --integration-http-method POST \
    --uri "arn:aws:apigateway:${REGION}:lambda:path/2015-03-31/functions/${LAMBDA_ARN}/invocations" \
    --request-parameters integration.request.path.proxy='method.request.path.proxy' \
    2>/dev/null && echo "   ✅ Integração configurada no {proxy+}" || echo "   ℹ️  Integração já existe"

echo ""

# Adicionar permissão para API Gateway invocar Lambda
echo "🔐 [6/8] Configurando Permissões..."
awslocal lambda add-permission \
    --function-name ${LAMBDA_NAME} \
    --statement-id apigateway-invoke \
    --action lambda:InvokeFunction \
    --principal apigateway.amazonaws.com \
    --source-arn "arn:aws:execute-api:${REGION}:000000000000:${API_ID}/*/*" \
    2>/dev/null && echo "   ✅ Permissão configurada" || echo "   ℹ️  Permissão já existe"

echo ""

# Deploy da API
echo "🚀 [7/8] Fazendo Deploy da API..."
awslocal apigateway create-deployment \
    --rest-api-id ${API_ID} \
    --stage-name prod \
    2>/dev/null && echo "   ✅ API deployada no stage 'prod'" || echo "   ℹ️  Deployment atualizado"

echo ""

# Verificar Lambda
echo "📋 [8/8] Verificando Recursos..."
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
echo "💾 Tabela: ${TABLE_NAME}"
echo "🌐 API ID: ${API_ID}"
echo ""
echo "📍 Endpoints disponíveis:"
echo "  GET  http://localhost:4566/restapis/${API_ID}/prod/_user_request_/items"
echo "  POST http://localhost:4566/restapis/${API_ID}/prod/_user_request_/items"
echo "  GET  http://localhost:4566/restapis/${API_ID}/prod/_user_request_/health"
echo ""
echo "Para testar:"
echo "  # Criar item"
echo "  curl -X POST http://localhost:4566/restapis/${API_ID}/prod/_user_request_/items \\"
echo "    -H 'Content-Type: application/json' \\"
echo "    -d '{\"code\": 1, \"name\": \"Produto A\"}'"
echo ""
echo "  # Listar itens"
echo "  curl http://localhost:4566/restapis/${API_ID}/prod/_user_request_/items"
echo ""
echo "Para ver os logs:"
echo "  awslocal logs tail /aws/lambda/${LAMBDA_NAME} --follow"
echo ""
