#!/bin/bash

echo "=========================================="
echo "🚀 Iniciando Deploy Lambda 04 com API Gateway"
echo "=========================================="
echo ""

# Definir variáveis
LAMBDA_NAME="04-lambda"
LAMBDA_DIR="/docker-entrypoint-initaws.d/lambdas/04"
API_NAME="lambda-04-api"
REGION="us-east-1"

# Deploy da Lambda
echo "🎯 [1/7] Instalando Dependências..."

# Ir para o diretório raiz para instalar dependências
cd /docker-entrypoint-initaws.d

if [ ! -f "package.json" ]; then
    echo "   ❌ Erro: package.json não encontrado!"
    exit 1
fi

echo "   📥 Executando npm install..."
npm install --silent --no-progress 2>/dev/null && echo "   ✅ Dependências instaladas" || echo "   ℹ️  Erro ao instalar dependências"

echo ""

echo "🎯 [2/7] Fazendo Deploy da Lambda 04..."

# Ir para o diretório temporário
cd /tmp
rm -rf lambda-04-build
mkdir -p lambda-04-build

# Copiar arquivos da lambda
cp -r ${LAMBDA_DIR}/* lambda-04-build/

# Copiar node_modules
if [ -d "/docker-entrypoint-initaws.d/node_modules" ]; then
    cp -r /docker-entrypoint-initaws.d/node_modules lambda-04-build/
    echo "   ✅ node_modules copiado"
else
    echo "   ⚠️  node_modules não encontrado"
fi

# Criar ZIP
cd lambda-04-build
echo "   📦 Criando ZIP com dependências..."
zip -q -r /tmp/04-lambda.zip .

echo "   🚀 Fazendo upload para LocalStack..."
awslocal lambda create-function \
    --function-name ${LAMBDA_NAME} \
    --runtime nodejs20.x \
    --role arn:aws:iam::000000000000:role/lambda-role \
    --handler index.handler \
    --zip-file fileb:///tmp/04-lambda.zip \
    --timeout 30 \
    --memory-size 256 \
    --description "Lambda 04 - REST API with Fastify" \
    2>/dev/null && echo "   ✅ Lambda criada com sucesso!" || echo "   ℹ️  Lambda já existe"

# Limpar arquivos temporários
rm -f /tmp/04-lambda.zip
rm -rf /tmp/lambda-04-build

echo ""

# Obter ARN da Lambda
LAMBDA_ARN=$(awslocal lambda get-function --function-name ${LAMBDA_NAME} --query 'Configuration.FunctionArn' --output text)
echo "   📍 Lambda ARN: ${LAMBDA_ARN}"

echo ""

# Criar API Gateway
echo "🌐 [3/7] Criando API Gateway..."

API_ID=$(awslocal apigateway create-rest-api \
    --name ${API_NAME} \
    --description "REST API for Lambda 04" \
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

echo "🔧 [4/7] Configurando Recursos e Métodos..."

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
echo "🔐 [5/7] Configurando Permissões..."
awslocal lambda add-permission \
    --function-name ${LAMBDA_NAME} \
    --statement-id apigateway-invoke \
    --action lambda:InvokeFunction \
    --principal apigateway.amazonaws.com \
    --source-arn "arn:aws:execute-api:${REGION}:000000000000:${API_ID}/*/*" \
    2>/dev/null && echo "   ✅ Permissão configurada" || echo "   ℹ️  Permissão já existe"

echo ""

# Deploy da API
echo "🚀 [6/7] Fazendo Deploy da API..."
awslocal apigateway create-deployment \
    --rest-api-id ${API_ID} \
    --stage-name prod \
    2>/dev/null && echo "   ✅ API deployada no stage 'prod'" || echo "   ℹ️  Deployment atualizado"

echo ""

# Verificar Lambda
echo "📋 [7/7] Verificando Lambda..."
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
echo "🌐 API ID: ${API_ID}"
echo ""
echo "📍 Endpoints disponíveis:"
echo "  GET http://localhost:4566/restapis/${API_ID}/prod/_user_request_/"
echo "  GET http://localhost:4566/restapis/${API_ID}/prod/_user_request_/health"
echo ""
echo "Para testar:"
echo "  curl http://localhost:4566/restapis/${API_ID}/prod/_user_request_/"
echo "  curl http://localhost:4566/restapis/${API_ID}/prod/_user_request_/health"
echo ""
echo "Para ver os logs:"
echo "  awslocal logs tail /aws/lambda/${LAMBDA_NAME} --follow"
echo ""
