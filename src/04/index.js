const fastify = require('fastify');
const awsLambdaFastify = require('@fastify/aws-lambda');

// Cria aplicação Fastify
const app = fastify({
  logger: true
});

// Define rotas
app.get('/', async (request, reply) => {
  return {
    message: 'Hello World!',
    timestamp: new Date().toISOString()
  };
});

app.get('/health', async (request, reply) => {
  return {
    status: 'healthy',
    timestamp: new Date().toISOString()
  };
});

// Exporta handler Lambda
exports.handler = awsLambdaFastify(app);
