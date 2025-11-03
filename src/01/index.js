exports.handler = async (event) => {
    console.log('📥 Evento recebido:', JSON.stringify(event, null, 2));

    // Pegar o nome do evento ou usar 'Mundo' como padrão
    const name = event.name || 'Mundo';

    // Criar resposta
    const response = {
        statusCode: 200,
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({
            message: `Olá, ${name}! 👋`,
            timestamp: new Date().toISOString(),
            evento: event
        })
    };

    console.log('📤 Resposta:', JSON.stringify(response, null, 2));

    return response;
};