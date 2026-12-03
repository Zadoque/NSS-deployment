export const ROLES = {
 CHEFE_GERAL:'Chefe Geral', ADMINISTRADOR:'Administrador', AGENTE_EPIDEMIOLOGICO:'Agente Epidemiológico', ANALISTA_DADOS:'Analista de Dados', ESCRITOR_CHEFE:'Escritor-Chefe', ESCRITOR:'Escritor', REPRESENTANTE_CLINICA:'Representante de Clínica', REPRESENTANTE_MUNICIPAL:'Representante Municipal', USUARIO_COMUM:'Usuário Comum'
};
export const AUTO_MAP_ROLES = ['CHEFE_GERAL','ADMINISTRADOR','AGENTE_EPIDEMIOLOGICO','ANALISTA_DADOS','ESCRITOR_CHEFE'];
const names = ['Alex Ribeiro','Beatriz Nogueira','Caio Monteiro','Daniela Rocha','Elisa Nascimento','Fabio Lopes','Gabriela Teixeira','Henrique Costa','Iara Santos'];
export const ACCOUNTS = Object.keys(ROLES).map((r,i)=>({id:`p${i+1}`,name:names[i],email:`teste${i+1}@example.test`,roles:[r],grants:r==='ESCRITOR'?['map.human.view']:r==='REPRESENTANTE_CLINICA'?['map.animal.view']:[],demoLabel:ROLES[r]})).concat([
 {id:'m1',name:'Perfil combinado A',email:'combinado1@example.test',roles:['ESCRITOR','REPRESENTANTE_CLINICA','USUARIO_COMUM'],grants:['map.animal.view'],demoLabel:'Escritor + Clínica + Comum'},
 {id:'m2',name:'Perfil combinado B',email:'combinado2@example.test',roles:['ANALISTA_DADOS','ESCRITOR','USUARIO_COMUM'],grants:[],demoLabel:'Analista + Escritor + Comum'},
 {id:'m3',name:'Perfil combinado C',email:'combinado3@example.test',roles:['REPRESENTANTE_MUNICIPAL','REPRESENTANTE_CLINICA','USUARIO_COMUM'],grants:[],demoLabel:'Município + Clínica + Comum'},
 {id:'m4',name:'Perfil combinado D',email:'combinado4@example.test',roles:['AGENTE_EPIDEMIOLOGICO','ESCRITOR','REPRESENTANTE_CLINICA'],grants:[],demoLabel:'Epidemiologia + Escritor + Clínica'},
 {id:'m5',name:'Perfil combinado E',email:'combinado5@example.test',roles:['ESCRITOR_CHEFE','REPRESENTANTE_MUNICIPAL','USUARIO_COMUM'],grants:[],demoLabel:'Escritor-Chefe + Município + Comum'}
]);
export const NEWS = [
 {id:'origem',title:'Por que o município de notificação é importante?',category:'Entenda os dados',date:'2026-11-18',summary:'A unidade que registra uma notificação pode estar em um território diferente daquele onde a pessoa ou o animal mora.',paragraphs:['Uma notificação está vinculada ao serviço responsável pelo registro. O local da unidade notificadora não identifica, necessariamente, onde o evento ocorreu.','Ao consultar um indicador, confira a informação de base geográfica. Ela informa se a distribuição considera a unidade notificadora, o município de notificação ou outro critério validado.','Na prévia da ESPORO, há apenas agregação por município de notificação. Não é possível consultar bairros ou distritos dessa fonte.']},
 {id:'notificacoes',title:'Notificações e casos confirmados: qual é a diferença?',category:'Entenda os dados',date:'2026-11-11',summary:'A contagem de notificações mostra registros recebidos; não equivale automaticamente a diagnósticos confirmados.',paragraphs:['Uma notificação é o registro de um evento de interesse para a vigilância. A confirmação de um caso depende das regras específicas da doença e dos processos de investigação.','Nos painéis, a unidade de medida fica indicada próxima aos números. Ao comparar períodos, observe eventuais alterações de fonte, cobertura ou definição.','Dados indisponíveis e contagens iguais a zero devem ser mostrados de formas diferentes.']},
 {id:'cobertura',title:'Como interpretar cobertura parcial em um boletim',category:'Guia de leitura',date:'2026-11-02',summary:'Uma série pode estar disponível para apenas parte dos municípios ou períodos previstos.',paragraphs:['Cobertura parcial significa que a publicação não contempla necessariamente todos os registros ou unidades esperados.','Cada boletim deve informar a fonte, o período, a data de publicação e as limitações relevantes.','Não compare diretamente totais de fontes com coberturas distintas sem verificar a metodologia.']},
 {id:'animais',title:'O que a fonte histórica de ESPORO permite consultar',category:'Saúde animal',date:'2026-10-29',summary:'A série histórica é municipal, contém idade não informada e não permite atribuir notificações a bairros.',paragraphs:['Na versão 1.6, a ESPORO histórica é apresentada somente por município de notificação. Não são inferidos bairros ou distritos a partir de clínicas, endereços ou códigos CNES.','As categorias sem idade são mantidas como Não informado. A ausência de idade não elimina o registro do total de notificações elegíveis.','A fonte histórica e a fonte de notificações clínicas verificadas são independentes. Seus resultados não são somados automaticamente.']}
];
export const BULLETINS = [
 {id:'bh',title:'Boletim de exemplo — notificações humanas',status:'EXEMPLO',date:'2026-10-31',scope:'Brasil · municípios de notificação',source:'SINAN',summary:'Estrutura ilustrativa de publicação com fonte, período e cobertura.'},
 {id:'ba',title:'Boletim de exemplo — saúde animal',status:'EXEMPLO',date:'2026-10-31',scope:'Campos dos Goytacazes · nível municipal',source:'ESPORO_HISTORICAL_GABRIEL',summary:'Sem bairro ou distrito; idade não informada preservada.'}
];
export const CLINICS = [{id:'c1',name:'Clínica Veterinária Exemplo — Centro',municipality:'Campos dos Goytacazes',active:true},{id:'c2',name:'Clínica Veterinária Exemplo — Guarus',municipality:'Campos dos Goytacazes',active:true}];
export const EMAIL_TEMPLATES = [
 ['INVITATION','Convite para acesso','Você recebeu um convite para participar do NSS. O link de aceite tem validade de 72 horas.'],
 ['PASSWORD_RESET','Redefinição de senha','Recebemos uma solicitação de redefinição de senha. O link expira em uma hora.'],
 ['VERIFY_EMAIL','Confirmação do endereço de e-mail','Confirme o endereço de e-mail usado no pedido de acesso em até 24 horas.'],
 ['ACCESS_REQUEST_RECEIVED','Novo pedido de acesso para revisão','Um endereço verificado enviou uma solicitação de acesso. Consulte a fila autenticada.'],
 ['ACCESS_REQUEST_REVIEW','Atualização do pedido de acesso','Há uma atualização no acompanhamento da solicitação. Consulte o protocolo.'],
 ['ACCESS_APPROVED','Solicitação de acesso aprovada','Seu pedido foi aprovado. Utilize o link de primeiro acesso dentro do prazo indicado.'],
 ['ACCESS_DENIED','Resultado da solicitação de acesso','O pedido não foi aprovado. Consulte as orientações e o prazo para nova solicitação.'],
 ['BULLETIN_PENDING_REVIEW','Boletim disponível para revisão','Um boletim gerado a partir de fonte elegível aguarda decisão de publicação.'],
 ['FILE_RECEIVED','Arquivo municipal recebido','O arquivo foi recebido para validação. O recebimento não significa publicação dos dados.'],
 ['VET_NOTIFICATION_RECEIPT','Registro de notificação veterinária','A notificação recebeu um protocolo. O recibo não contém informações clínicas identificáveis.']
];
export const MOCK_HUMAN = [{place:'Campos dos Goytacazes',value:42},{place:'Macaé',value:31},{place:'São João da Barra',value:19},{place:'Quissamã',value:12}];
export const MOCK_ANIMAL = {
 ESPORO_HISTORICAL_GABRIEL:{label:'Fonte histórica',status:'PARTIAL',municipalCount:38,ageUnknown:26,species:[['Felinos',35],['Caninos',3]],note:'Idade não informada em parte dos registros. Fonte histórica ilustrativa.'},
 VET_WEB_VERIFIED:{label:'Notificações clínicas verificadas',status:'UNAVAILABLE',municipalCount:null,ageUnknown:null,species:[],note:'Não há publicação clínica disponível nesta prévia. Isso não significa zero notificações.'}
};
