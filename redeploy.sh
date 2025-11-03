#!/bin/bash

# Script para re-deploy de Lambdas no LocalStack
# Uso: ./redeploy.sh <numero-da-lambda>
# Exemplo: ./redeploy.sh 01

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Função para exibir uso
usage() {
    echo -e "${YELLOW}Uso:${NC} ./redeploy.sh <numero-da-lambda>"
    echo -e "${YELLOW}Exemplo:${NC} ./redeploy.sh 01"
    echo ""
    echo -e "${BLUE}Lambdas disponíveis:${NC}"
    for dir in src/*/; do
        lambda_num=$(basename "$dir")
        echo "  - $lambda_num"
    done
    exit 1
}

# Verificar se foi passado o número da lambda
if [ -z "$1" ]; then
    echo -e "${RED}❌ Erro: Número da lambda não especificado${NC}"
    echo ""
    usage
fi

LAMBDA_NUM=$1
LAMBDA_NAME="${LAMBDA_NUM}-lambda"
LAMBDA_DIR="./src/${LAMBDA_NUM}"

# Verificar se o diretório existe
if [ ! -d "$LAMBDA_DIR" ]; then
    echo -e "${RED}❌ Erro: Diretório $LAMBDA_DIR não encontrado${NC}"
    echo ""
    usage
fi

# Verificar se o index.js existe
if [ ! -f "$LAMBDA_DIR/index.js" ]; then
    echo -e "${RED}❌ Erro: $LAMBDA_DIR/index.js não encontrado${NC}"
    exit 1
fi

# Verificar se o LocalStack está rodando
if ! docker ps | grep -q localstack-main; then
    echo -e "${RED}❌ Erro: LocalStack não está rodando${NC}"
    echo -e "${YELLOW}Execute:${NC} docker compose up -d"
    exit 1
fi

echo ""
echo -e "${BLUE}=========================================="
echo "🔄 Re-deploy Lambda $LAMBDA_NUM"
echo -e "==========================================${NC}"
echo ""

# Criar ZIP temporário com node_modules
echo -e "${YELLOW}📦 [1/3] Empacotando código...${NC}"

# Criar diretório temporário de build
BUILD_DIR="/tmp/${LAMBDA_NAME}-build-$(date +%s)"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

# Copiar arquivos da lambda
cp -r "$LAMBDA_DIR"/* "$BUILD_DIR/"
echo -e "   📁 Arquivos da Lambda copiados"

# Copiar node_modules se existir no diretório raiz
if [ -d "./node_modules" ]; then
    cp -r ./node_modules "$BUILD_DIR/"
    echo -e "   📦 node_modules copiado"
else
    echo -e "   ℹ️  node_modules não encontrado (Lambda sem dependências externas)"
fi

# Criar ZIP
cd "$BUILD_DIR"
ZIP_FILE="/tmp/${LAMBDA_NAME}-$(date +%s).zip"
zip -q -r "$ZIP_FILE" .
echo -e "${GREEN}   ✅ ZIP criado: $(basename $ZIP_FILE)${NC}"

# Voltar para o diretório raiz e limpar build
cd - > /dev/null
rm -rf "$BUILD_DIR"

# Atualizar código da Lambda
echo ""
echo -e "${YELLOW}🚀 [2/3] Atualizando Lambda no LocalStack...${NC}"

# Executar update e capturar resultado
UPDATE_OUTPUT=$(aws --endpoint-url=http://localhost:4566 lambda update-function-code \
    --function-name "${LAMBDA_NAME}" \
    --zip-file "fileb://${ZIP_FILE}" \
    --query '{FunctionName:FunctionName,CodeSize:CodeSize,LastModified:LastModified,State:State}' \
    --output json 2>&1)

UPDATE_STATUS=$?

if [ $UPDATE_STATUS -eq 0 ]; then
    echo -e "${GREEN}   ✅ Lambda atualizada com sucesso!${NC}"
    # Extrair informações do output
    CODE_SIZE=$(echo "$UPDATE_OUTPUT" | grep -o '"CodeSize": [0-9]*' | grep -o '[0-9]*')
    if [ -n "$CODE_SIZE" ]; then
        echo -e "${BLUE}   📊 Tamanho do código: ${CODE_SIZE} bytes${NC}"
    fi
else
    echo -e "${RED}   ❌ Erro ao atualizar Lambda${NC}"
    echo -e "${RED}   Detalhes: $UPDATE_OUTPUT${NC}"
    rm -f "$ZIP_FILE"
    exit 1
fi

# Limpar arquivo temporário
rm -f "$ZIP_FILE"

# Verificar a Lambda
echo ""
echo -e "${YELLOW}📋 [3/3] Verificando Lambda...${NC}"
aws --endpoint-url=http://localhost:4566 lambda get-function-configuration \
    --function-name "${LAMBDA_NAME}" \
    --query '{Nome:FunctionName,Runtime:Runtime,Handler:Handler,LastModified:LastModified,CodeSize:CodeSize}' \
    --output table

echo ""
echo -e "${GREEN}=========================================="
echo "✨ Re-deploy Concluído!"
echo -e "==========================================${NC}"
echo ""
echo -e "${BLUE}🧪 Teste a Lambda com:${NC}"
echo -e "   aws --endpoint-url=http://localhost:4566 lambda invoke \\"
echo -e "     --function-name ${LAMBDA_NAME} \\"
echo -e "     --payload '{\"test\":\"data\"}' \\"
echo -e "     /tmp/output.json && cat /tmp/output.json"
echo ""
