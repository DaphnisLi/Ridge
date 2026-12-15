import type { Dict } from "../types";

export const ptBR: Dict = {
  meta: {
    title: "Ridge — Ilha Dinâmica para macOS",
    description:
      "O Ridge leva a Ilha Dinâmica para o Mac. Em telas com recorte, ela se funde ao recorte; nas demais, vira uma cápsula na borda superior. Avisos, música, timer de foco e capturas de tela em um só lugar. US$19.9, compra única.",
  },
  a11y: {
    brand: "Início do Ridge",
    nav: "Navegação principal",
    lang: "Idioma",
    pause: "Pausar a demonstração",
    play: "Reproduzir a demonstração",
    scenes: "Cenas da demonstração",
    stageNotch: "Tela de MacBook com recorte recriada, mostrando o Ridge na forma de recorte.",
    stageCapsule: "Tela externa sem recorte recriada, mostrando o Ridge na forma de cápsula.",
  },
  nav: { demo: "Demonstração", features: "Recursos", pricing: "Preço", faq: "Perguntas frequentes", download: "Baixar" },
  hero: {
    eyebrow: "Ilha Dinâmica para macOS",
    lead: "Com recorte, ela se funde a ele. Sem recorte, vira uma cápsula na borda superior da tela. Avisos, música, foco e capturas de tela, tudo em um só lugar.",
    ctaPrimary: "Baixar grátis",
    ctaSecondary: "Preço",
    note: "Requer macOS 15.2 ou posterior",
  },
  demo: {
    viewFull: "Visão completa",
    viewZoom: "Close-up",
    notch: {
      eyebrow: "Telas com recorte",
      title: "Com recorte, ela cresce a partir dele.",
      body: "A ilha se funde ao recorte e se estende para os dois lados. Quando recolhe, só a câmera fica.",
    },
    capsule: {
      eyebrow: "Telas sem recorte",
      title: "Sem recorte, ela vira uma cápsula.",
      body: "Os mesmos widgets e o mesmo movimento, desenhados como uma cápsula de cantos arredondados no topo da tela. Quando não há nada para mostrar, ela some por completo.",
    },
  },
  scenes: {
    idle: {
      title: "Em repouso",
      notch: "Quando não há nada para mostrar, só o recorte permanece. Nenhuma ilha vazia é desenhada.",
      capsule: "Quando não há nada para mostrar, a cápsula some por completo.",
    },
    music: {
      title: "Reproduzindo",
      notch: "Toque em Reproduzir no Música: a capa e o equalizador aparecem dos dois lados do recorte. Leve o ponteiro até a ilha para expandir o título, o progresso e os controles.",
      capsule: "Toque em Reproduzir no Música: a capa e o equalizador dividem uma cápsula estreita. Leve o ponteiro até a cápsula para expandir o título, o progresso e os controles.",
    },
    copied: {
      title: "Copiado",
      notch: "Depois de copiar, uma pequena ilha redonda aparece à direita do recorte por cerca de 1,4 segundo.",
      capsule: "Depois de copiar, uma pequena ilha redonda aparece no topo da tela.",
    },
    dual: {
      title: "Dois ao mesmo tempo",
      notch: "Música e “Copiado” juntos: a música na asa esquerda e a ilha redonda à direita.",
      capsule: "A música e “Copiado” formam duas cápsulas lado a lado.",
    },
    focusMedia: {
      title: "Foco + música",
      notch: "Timer e música juntos: o timer fica com a asa esquerda e a música, com a direita.",
      capsule: "O timer e a música ficam lado a lado em duas cápsulas.",
    },
    focus: {
      title: "Timer de foco",
      notch: "A contagem regressiva fica sobre o recorte como um anel e o tempo restante. Leve o ponteiro até a ilha e o anel dá lugar a “+5m” e a um botão para parar.",
      capsule: "A contagem regressiva vira uma cápsula. Leve o ponteiro até a cápsula e o anel dá lugar a “+5m” e a um botão para parar.",
    },
    download: {
      title: "Downloads",
      notch: "Enquanto um download acontece, o status fica à esquerda e o progresso à direita. Ao terminar, a ilha se abre em um painel com o nome do arquivo, o tamanho, a pasta e uma marca de verificação.",
      capsule: "Enquanto um download acontece, status, progresso e porcentagem ficam em uma linha. Ao terminar, a cápsula se abre em um painel com o nome do arquivo, o tamanho, a pasta e uma marca de verificação.",
    },
    meeting: {
      title: "Lembrete de reunião",
      notch: "Antes de a reunião começar, a ilha mostra uma contagem regressiva. Leve o ponteiro até a ilha e a asa esquerda mostra o nome da reunião, enquanto a direita vira um botão “Participar”.",
      capsule: "Antes de a reunião começar, a ilha mostra uma contagem regressiva. Leve o ponteiro até a ilha para ver o nome da reunião e um botão “Participar”.",
    },
    tip: {
      title: "Avisos",
      notch: "Um aviso como “Bateria fraca” aparece dos dois lados do recorte: o ícone do acessório à esquerda e um pequeno anel de carga à direita. Recolhe depois de cerca de dois segundos.",
      capsule: "Um aviso sozinho vira uma cápsula centralizada, com o ícone do acessório e um pequeno anel de carga, e recolhe depois de cerca de dois segundos.",
    },
    battery: {
      title: "Bateria do Mac",
      notch: "Quando a bateria do seu Mac está baixa, a ilha se abre em um painel com o nível de carga e um ícone de bateria grande, e some depois de cerca de três segundos.",
      capsule: "Quando a bateria do seu Mac está baixa, a cápsula se abre em um painel com o nível de carga e um ícone de bateria grande, e some depois de cerca de três segundos.",
    },
    network: {
      title: "Rede",
      notch: "Quando o Wi-Fi se conecta, o nome da rede e a latência aparecem ao lado do recorte e somem depois de cerca de três segundos.",
      capsule: "Quando o Wi-Fi se conecta, o nome da rede e a latência aparecem em uma cápsula e somem depois de cerca de três segundos.",
    },
    memory: {
      title: "Pressão de memória",
      notch: "Quando falta memória, o uso aparece ao lado do recorte. Leve o ponteiro até a ilha para silenciar os alertas ou abrir os processos.",
      capsule: "Quando falta memória, o uso aparece em uma cápsula. Leve o ponteiro até a cápsula para silenciar os alertas ou abrir os processos.",
    },
    screenCapture: {
      title: "Captura de tela",
      notch: "Captura e rolagem ficam lado a lado. Leve o ponteiro até a ilha e pressione Tab para alternar entre elas.",
      capsule: "Captura e rolagem ficam lado a lado. Leve o ponteiro até a cápsula e pressione Tab para alternar entre elas.",
    },
    screenRecord: {
      title: "Gravação de tela",
      notch: "Durante a gravação, um ponto vermelho e o tempo decorrido são exibidos. Leve o ponteiro até a ilha para parar.",
      capsule: "Durante a gravação, um ponto vermelho e o tempo decorrido são exibidos. Leve o ponteiro até a cápsula para parar.",
    },
    colorPick: {
      title: "Seletor de cores",
      notch: "Enquanto o seletor está ativo, a ilha é só dele. Esc cancela.",
      capsule: "Enquanto o seletor está ativo, a ilha é só dele. Esc cancela.",
    },
  },
  island: {
    device: "Magic Mouse",
    downloading: "Baixando",
    downloaded: "Download concluído",
    open: "Abrir",
    screenshot: "Captura",
    longScreenshot: "Rolagem",
    stop: "Parar",
    pickColor: "Clique para capturar",
    cancel: "Cancelar",
    join: "Participar",
    meeting: "Revisão de design",
    folder: "Downloads",
    batteryLowTitle: "Bateria 12%",
    batteryLowSubtitle: "Conecte o carregador ou ative o Modo de Baixo Consumo",
  },
  desktop: {
    finder: "Finder",
    music: "Música",
    menus: ["Arquivo", "Editar", "Visualizar", "Ir", "Janela", "Ajuda"],
    sidebar: ["Mesa", "Documentos", "Downloads"],
    icons: ["Projetos", "Notas.txt"],
    musicSidebar: ["Início", "Rádio", "Biblioteca"],
  },
  features: {
    title: "Recursos",
    body: "Tudo o que o Ridge coloca na tela, agrupado por uso.",
    groups: [
      {
        title: "Avisos",
        body: "Só aparecem quando é preciso e recolhem depois de cerca de dois segundos. O tempo de exibição pode ser ajustado de 1 a 10 segundos.",
        items: [
          {
            title: "Avisos instantâneos",
            body: "Itens copiados, bateria dos acessórios e do Mac, mudanças de rede, modo Foco do sistema, pressão de memória, lembretes para se levantar e cotas de IA passam pelo mesmo canal.",
          },
          {
            title: "Lembretes de reunião",
            body: "O Ridge lê seu calendário e mostra uma contagem regressiva na ilha antes de a reunião começar, com uma cor que se intensifica conforme ela se aproxima. Leve o ponteiro até a ilha para participar com um clique.",
          },
          {
            title: "Downloads",
            body: "O Ridge acompanha os downloads do navegador, mostra o progresso enquanto eles acontecem e oferece abrir o arquivo quando terminam.",
          },
        ],
      },
      {
        title: "Sempre presentes",
        body: "Enquanto estão ativos, ficam no topo da tela e podem dividir o espaço com um aviso, à esquerda e à direita.",
        items: [
          {
            title: "Reproduzindo",
            body: "A capa e o equalizador ficam dos dois lados do recorte. Leve o ponteiro até a ilha para ver o título, o progresso e os controles de reprodução.",
          },
          {
            title: "Timer de foco",
            body: "Contagem regressiva ou cronômetro, que pode ser estendida quando precisar, e ao final você vê por quanto tempo manteve o foco.",
          },
          {
            title: "Lado a lado",
            body: "Reuniões, downloads, timers, música e “Copiado” podem aparecer juntos e dividir as duas asas conforme a prioridade.",
          },
        ],
      },
      {
        title: "Ferramentas",
        body: "Comece com um atalho global ou pelo central de controle da barra de menus. Enquanto estão ativas, a ilha é só delas.",
        items: [
          {
            title: "Captura de tela e captura com rolagem",
            body: "⌥⌘S para uma captura de tela, ⌥⌘L para uma captura com rolagem. Passe o ponteiro sobre uma janela para se ajustar a ela, ou arraste para selecionar uma área livre. A captura com rolagem rola a página e junta as partes automaticamente.",
          },
          {
            title: "Gravação de tela",
            body: "⌥⌘R, selecione uma área e a gravação começa. A ilha mostra o tempo decorrido, e “Parar” salva o vídeo.",
          },
          {
            title: "Seletor de cores",
            body: "Capture qualquer cor da tela com o conta-gotas. O valor é copiado automaticamente.",
          },
          {
            title: "Reconhecimento de texto",
            body: "Desenhe um quadro sobre uma área da tela para reconhecer o texto dela. O resultado é copiado automaticamente.",
          },
        ],
      },
      {
        title: "Central de controle da barra de menus",
        body: "Clique no ícone do Ridge na barra de menus. Todo o resto está aqui.",
        items: [
          {
            title: "Área de Transferência",
            body: "Pesquise no histórico de cópias e recupere um item anterior com um clique.",
          },
          {
            title: "Relógio mundial, ações e volume",
            body: "Cidades fixadas, sua lista de ações e o volume por app, tudo no mesmo painel.",
          },
          {
            title: "Bateria dos acessórios",
            body: "Veja de relance a carga dos seus acessórios Bluetooth. Bateria fraca, cheia ou conexão também aparecem na ilha.",
          },
          {
            title: "AirDrop",
            body: "Arraste um arquivo até o recorte e a ilha se abre como área de entrega. Solte para iniciar um AirDrop.",
          },
        ],
      },
    ],
  },
  pricing: {
    title: "Preço",
    body: "Pague uma vez e use para sempre.",
    amount: "US$19.9",
    unit: "Compra única · Sem assinatura",
    items: [
      "Todos os recursos atuais estão incluídos",
      "As próximas atualizações estão incluídas",
      "Sem taxa anual e nada para renovar",
      "Não é preciso criar conta",
      "As permissões só são pedidas para os recursos que você ativa; tudo começa desligado",
    ],
    download: "Baixar grátis",
    buy: "Comprar (em breve)",
    trial: "Teste grátis por 3 dias após o download.",
    note: "Requer macOS 15.2 ou posterior.",
  },
  dialog: {
    title: "Escolha seu chip",
    lead: "Baixe o instalador correspondente ao seu Mac.",
    close: "Fechar",
    apple: { title: "Chip Apple", detail: "M1 / M2 / M3 / M4 …" },
    intel: { title: "Intel", detail: "Processadores Intel" },
    how: {
      title: "Como identificar seu chip",
      menu: "menu Apple",
      about: "Sobre Este Mac",
      chip: "Chip",
      note: "Apple mostra M1, M2, M3…; Intel mostra Intel …",
    },
    about: { title: "Sobre Este Mac", chip: "Chip", memory: "Memória" },
  },
  install: {
    title: "Instalar o Ridge",
    lead: "Abra o instalador baixado e arraste o Ridge para a pasta “{folder}”.",
    dragHint: "Arraste o ícone do Ridge para a pasta “{folder}”",
    dropped: "O Ridge agora está na pasta “{folder}”",
    steps: [
      { title: "Abrir o instalador", body: "Clique duas vezes no instalador do Ridge na pasta “{downloads}” para abrir a janela." },
      { title: "Arrastar para “{folder}”", body: "Arraste o ícone do Ridge, à esquerda, para a pasta “{folder}”, à direita, e solte para concluir a instalação." },
      { title: "Primeira abertura", body: "Se o macOS informar que o app veio da Internet ou de um desenvolvedor não identificado, clique em “Abrir”." },
    ],
    back: "Voltar ao início",
  },
  faq: {
    title: "Perguntas frequentes",
    items: [
      {
        q: "Como o Ridge decide entre o recorte e a cápsula?",
        a: "Ele olha apenas para o hardware. Se a tela tem recorte, a ilha se funde a ele. Se não tem, ela vira uma cápsula logo abaixo da borda superior. Cada tela é avaliada separadamente: em um MacBook com recorte, um monitor externo mostra a cápsula.",
      },
      {
        q: "Quais versões do macOS são compatíveis?",
        a: "macOS 15.2 ou posterior.",
      },
      {
        q: "É uma assinatura?",
        a: "Não. Você paga US$19.9 uma vez e pronto.",
      },
      {
        q: "De quais permissões o Ridge precisa?",
        a: "Elas são pedidas por recurso: calendário, gravação de tela, acessibilidade, Bluetooth, localização, acesso completo ao disco e monitoramento de entrada. Uma permissão só é solicitada quando você ativa o recurso correspondente, e sem a sua autorização ele não funciona.",
      },
      {
        q: "Meus dados são enviados para a internet?",
        a: "Suas configurações, o histórico da Área de Transferência e os registros de foco ficam no seu Mac. Só as cotações de ações e a verificação de atualizações precisam de conexão.",
      },
      {
        q: "Posso usar em mais de uma tela?",
        a: "Sim. Cada tela tem sua própria ilha, e você pode ativar ou desativar uma a uma. Os avisos aparecem em todas as telas; a expansão só acontece na tela em que está o ponteiro.",
      },
      {
        q: "A demonstração desta página é uma gravação de tela?",
        a: "Não. As telas são desenhadas com as mesmas medidas e valores de animação do app, para mostrar como as duas formas aparecem.",
      },
      {
        q: "Quais idiomas o app aceita?",
        a: "O app oferece chinês simplificado, chinês tradicional, inglês, japonês, coreano, alemão, francês, espanhol, português (Brasil), russo e italiano. Por padrão, segue o idioma do sistema; você pode alterá-lo em Ajustes › Geral.",
      },
    ],
  },
  footer: {
    note: "A ilha destas demonstrações é desenhada com as medidas e os valores de animação do app Ridge.",
    wallpaper: "O papel de parede da demonstração foi gerado por IA.",
    rights: "© 2026 Ridge",
  },
};
