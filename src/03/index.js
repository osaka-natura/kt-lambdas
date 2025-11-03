/**
 * Função Lambda disparada por fila SQS
 * Recebe mensagens do SQS e as exibe
 */
exports.handler = async (event, context) => {
  console.log('========== SQS MESSAGE RECEIVED ==========');

  try {
    // Processa cada mensagem no evento
    for (const record of event.Records) {
      // Extrai informações da mensagem SQS
      const messageId = record.messageId;
      const messageBody = record.body;
      const timestamp = record.attributes.SentTimestamp;
      const queueArn = record.eventSourceARN;
      const queueName = queueArn.split(':').pop();

      // Converte timestamp para data legível
      const date = new Date(parseInt(timestamp));
      const formattedDate = date.toISOString();

      // Imprime detalhes da mensagem
      console.log('\n--- Message Details ---');
      console.log('Queue:', queueName);
      console.log('Message ID:', messageId);
      console.log('Received At:', formattedDate);
      console.log('\n--- Message Content ---');
      console.log(messageBody);
      console.log('\n========================================');
    }

    return {
      statusCode: 200,
      body: JSON.stringify({
        message: 'Messages processed successfully',
        processedCount: event.Records.length
      })
    };

  } catch (error) {
    console.error('Error processing SQS message:', error);
    throw error;
  }
};
