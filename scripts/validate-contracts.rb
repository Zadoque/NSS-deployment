#!/usr/bin/env ruby
# Validates the normative OpenAPI and its documented domain coverage against the Java inventory.
require 'yaml'
require 'set'

ROOT = File.expand_path('..', __dir__)
CONTRACT_PATH = 'contracts/openapi-nss-v1.7.yaml'
BACKEND_PATH = 'contracts/comparison/openapi-nss-v1.7-backend-inventory.yaml'
HISTORICAL_PATH = 'contracts/historical/openapi-nss-v1.6-rfc.yaml'
DOMAIN_INDEX = 'contracts/README.md'
METHODS = %w[get put post delete patch options head trace].freeze

def load_yaml(relative)
  YAML.load_file(File.join(ROOT, relative), aliases: true)
rescue StandardError => e
  abort "#{relative}: YAML inválido: #{e.message}"
end

def operations(document, source)
  ids = Set.new
  document.fetch('paths').flat_map do |path, path_item|
    path_item.filter_map do |method, operation|
      next unless METHODS.include?(method.downcase)
      id = operation['operationId']
      abort "#{source}: operação #{method.upcase} #{path} sem operationId" unless id
      abort "#{source}: operationId duplicado: #{id}" unless ids.add?(id)
      tags = Array(operation['tags'])
      abort "#{source}: #{id} sem tag de domínio" if tags.empty?
      [method.upcase, path, id, tags]
    end
  end
end

def normalized_path(path)
  path.gsub(/\{[^}]+\}/, '{}')
end

def difference_paths(left, right, path = '$')
  if left.is_a?(Hash) && right.is_a?(Hash)
    (left.keys | right.keys).flat_map { |key| difference_paths(left[key], right[key], "#{path}.#{key}") }
  elsif left.is_a?(Array) && right.is_a?(Array)
    (0...[left.length, right.length].max).flat_map { |index| difference_paths(left[index], right[index], "#{path}[#{index}]") }
  elsif left == right
    []
  else
    [path]
  end
end

def resolve_local_refs(value, root, source, path = '$')
  case value
  when Hash
    value.each do |key, child|
      if key == '$ref'
        next unless child.start_with?('#/')
        target = child.delete_prefix('#/').split('/').map { |part| part.gsub('~1', '/').gsub('~0', '~') }
        resolved = target.reduce(root) do |node, segment|
          node.is_a?(Hash) ? node[segment] : nil
        end
        abort "#{source}: referência não resolvida #{child} em #{path}" if resolved.nil?
      else
        resolve_local_refs(child, root, source, "#{path}/#{key}")
      end
    end
  when Array
    value.each_with_index { |child, index| resolve_local_refs(child, root, source, "#{path}/#{index}") }
  end
end

contract = load_yaml(CONTRACT_PATH)
backend = load_yaml(BACKEND_PATH)
historical = load_yaml(HISTORICAL_PATH)
abort 'OpenAPI contratual deve estar na versão documental 1.7.0' unless contract.dig('info', 'version') == '1.7.0'
abort 'Inventário do backend deve identificar a release 1.7.0' unless backend.dig('info', 'version') == '1.7.0'
abort 'OpenAPI histórico deve permanecer em 1.6.0' unless historical.dig('info', 'version') == '1.6.0'
abort 'OpenAPI 1.7 precisa identificar RFC NSS v1.7 como oráculo' unless contract.dig('info', 'description').include?('RFC NSS v1.7')
package_baseline = File.join(ROOT, 'RFC_NSS_v1_7_Sistema_Completo/contratos/openapi-nss-v1.6-base.yaml')
abort 'A cópia histórica diverge do OpenAPI v1.6 incluído no pacote RFC v1.7' unless File.binread(File.join(ROOT, HISTORICAL_PATH)) == File.binread(package_baseline)
[ [contract, CONTRACT_PATH], [backend, BACKEND_PATH], [historical, HISTORICAL_PATH] ].each do |document, source|
  abort "#{source}: OpenAPI deve ser 3.1.0" unless document['openapi'] == '3.1.0'
  resolve_local_refs(document, document, source)
end

contract_ops = operations(contract, CONTRACT_PATH)
backend_ops = operations(backend, BACKEND_PATH)
historical_ops = operations(historical, HISTORICAL_PATH)
normalize_operation = ->(operation) { [operation[0], normalized_path(operation[1])] }
historical_keys = historical_ops.map(&normalize_operation).to_set
contract_operation_keys = contract_ops.map(&normalize_operation).to_set
historic_lost = historical_keys - contract_operation_keys
# The About page moved to static React content; only the public team remains dynamic.
approved_removed_operations = Set[
  ['GET', '/api/public/about'],
  ['PUT', '/api/v1/institutional/about']
]
unless historic_lost == approved_removed_operations
  abort "OpenAPI v1.7 remove operações históricas inesperadas: #{historic_lost.to_a.sort.inspect}"
end
new_contract_operations = contract_operation_keys - historical_keys
approved_new_operations = Set[
  ['GET', '/api/v1/me/activity'],
  ['GET', '/api/v1/auth/csrf'], ['GET', '/api/v1/auth/first-access'],
  ['POST', '/api/v1/auth/first-access'], ['POST', '/api/v1/auth/password-reset/request'],
  ['POST', '/api/v1/auth/password-reset/complete'], ['POST', '/api/public/access-requests/resend'],
  ['GET', '/api/v1/admin/users'], ['POST', '/api/v1/admin/users'],
  ['PATCH', '/api/v1/admin/users/{}/activation'], ['POST', '/api/v1/admin/users/{}/password-reset'],
  ['GET', '/api/v1/admin/users/invitations'], ['POST', '/api/v1/admin/users/invitations/{}/renew'],
  ['POST', '/api/v1/admin/users/invitations/{}/cancel'], ['GET', '/api/v1/diseases'],
  ['GET', '/api/public/team'], ['GET', '/api/v1/institutional/team'], ['PUT', '/api/v1/institutional/team'],
  ['GET', '/api/v1/epidemiology/region'], ['GET', '/api/v1/epidemiology/state'],
  ['GET', '/api/public/brand'], ['GET', '/api/public/brand/assets/{}'],
  ['GET', '/api/public/bulletins/{}/html'], ['GET', '/api/public/bulletins/{}/pdf'],
  ['POST', '/api/v1/media'], ['POST', '/api/v1/media/{}/references/{}'],
  ['GET', '/api/v1/posts'], ['GET', '/api/v1/posts/{}'], ['GET', '/api/v1/media/{}'],
  ['POST', '/api/v1/animal/notifications/{}/review']
].to_set
unless new_contract_operations == approved_new_operations
  abort "Operações novas em relação à base v1.6 mudaram; revisar com a RFC v1.7: #{new_contract_operations.to_a.sort.inspect}"
end

csv_exports = %w[/api/v1/epidemiology/export /api/v1/animal/epidemiology/export]
human_queries = %w[/api/v1/epidemiology/municipalities /api/v1/epidemiology/districts /api/v1/epidemiology/neighborhoods]
animal_queries = %w[/api/v1/animal/epidemiology/summary /api/v1/animal/epidemiology/municipalities /api/v1/animal/epidemiology/metadata]
approved_analytics_deltas = (human_queries + animal_queries + csv_exports + ['/api/v1/epidemiology/metadata']).to_set
historical.fetch('paths').each do |path, path_item|
  path_item.each do |method, old_operation|
    next unless METHODS.include?(method.downcase)
    new_operation = contract.dig('paths', path, method)
    next if new_operation.nil? && approved_removed_operations.include?([method.upcase, path])
    comparable = Marshal.load(Marshal.dump(new_operation))
    if method == 'get' && %w[/api/public/posts /api/public/posts/{slug} /api/public/search].include?(path)
      comparable['responses']['200'] = Marshal.load(Marshal.dump(old_operation['responses']['200']))
    end
    if path == '/api/public/access-requests/status' && method == 'get'
      comparable['responses']['200'] = Marshal.load(Marshal.dump(old_operation['responses']['200']))
    end
    if path == '/api/public/media/{assetId}' && method == 'get'
      response = new_operation.dig('responses', '200')
      binary = { 'schema' => { 'type' => 'string', 'format' => 'binary' } }
      approved_summary = 'Servir mídia apenas se existir referência pública ativa em publicação ou foto de integrante visível'
      unless new_operation['summary'] == approved_summary &&
          %w[image/jpeg image/png image/webp].all? { |type| response.dig('content', type) == binary } &&
          response['headers'] == { 'Cache-Control' => { 'schema' => { 'type' => 'string' }, 'description' => 'no-store porque a publicação da referência pode ser alterada.' } }
        abort 'GET /api/public/media/{assetId}: delta de mídia pública fora do contrato aprovado'
      end
      comparable['summary'] = old_operation['summary']
      comparable['responses']['200'] = Marshal.load(Marshal.dump(old_operation['responses']['200']))
    end
    if path == '/api/v1/access-requests/{requestId}/decision' && method == 'post'
      comparable['parameters'] = Marshal.load(Marshal.dump(old_operation['parameters']))
    end
    if path == '/api/v1/bulletins/{bulletinId}/unpublish' && method == 'post'
      comparable.dig('requestBody', 'content', 'application/json', 'schema')['$ref'] =
        '#/components/schemas/PublishAction'
    end
    if path == '/api/v1/posts/{postId}/unpublish' && method == 'post'
      comparable.dig('requestBody', 'content', 'application/json', 'schema')['$ref'] =
        '#/components/schemas/PublishAction'
    end
    if method == 'get' && approved_analytics_deltas.include?(path)
      # These attributes are amended by the approved frontend readiness plan.
      %w[parameters description x-required-permission].each do |key|
        old_operation.key?(key) ? comparable[key] = old_operation[key] : comparable.delete(key)
      end
      if (human_queries + ['/api/v1/epidemiology/metadata', '/api/v1/animal/epidemiology/metadata']).include?(path)
        comparable['responses']['200'] = Marshal.load(Marshal.dump(old_operation['responses']['200']))
      end
    end
    if csv_exports.include?(path) && method == 'get'
      content = comparable.dig('responses', '200', 'content')
      csv = content&.delete('text/csv')
      content['application/json'] = csv if csv
    end
    abort "Operação base alterada além dos deltas autorizados: #{method.upcase} #{path}" unless comparable == old_operation
  end
end
historical_components = historical.fetch('components')
contract_components = contract.fetch('components')
historical_components.each do |section, entries|
  next if section == 'schemas'
  abort "Seção components.#{section} da base v1.6 mudou" unless contract_components[section] == entries
end
old_schemas = historical_components.fetch('schemas')
new_schemas = contract_components.fetch('schemas')
abort 'Schemas da base v1.6 foram removidos' unless (old_schemas.keys - new_schemas.keys).to_set == Set['AboutPage']
approved_new_schemas = %w[ActivityPage VeterinaryReviewInput RichNode RichMark AssetReferenceInput CmsAsset BrandManifest AnalyticsResult HumanMetadata AnimalMetadata AnimalCoverage PublicAccessRequestTracking PublicPost PublicPostPage DiseaseList PasswordResetCompleteInput PasswordResetRequest FirstAccessInput FirstAccessDetails AccountInvitation ManagedUser GrantSummary AccountInvitationInput ManagedUserPage BulletinUnpublishAction PostUnpublishAction TeamRequest TeamMemberInput TeamResponse TeamMember].to_set
abort 'Schemas novos mudaram fora do inventário aprovado' unless (new_schemas.keys - old_schemas.keys).to_set == approved_new_schemas
changed_schemas = old_schemas.keys & new_schemas.keys.select { |name| old_schemas[name] != new_schemas[name] }
approved_changed_schemas = %w[AccessRequest AccessDecision AccessRequestStatus VetNotificationInput VetNotification PostInput RichDocument Post AnimalEpidemiology]
abort "Schemas alterados sem previsão na implementação aprovada: #{changed_schemas.inspect}" unless changed_schemas.sort == approved_changed_schemas.sort
old_vet_input = Marshal.load(Marshal.dump(old_schemas.fetch('VetNotificationInput')))
new_vet_input = Marshal.load(Marshal.dump(new_schemas.fetch('VetNotificationInput')))
municipality_field = new_vet_input.dig('properties')&.delete('notificationMunicipalityIbge')
new_vet_input['properties']['ageValue'] = old_vet_input['properties']['ageValue']
new_vet_input['properties']['ageUnknownReason'] = old_vet_input['properties']['ageUnknownReason']
abort 'Declaração de fonte deve ser afirmativa' unless new_vet_input.dig('properties', 'sourceDeclaration', 'const') == true
new_vet_input['properties']['sourceDeclaration'] = old_vet_input['properties']['sourceDeclaration']
abort 'VetNotificationInput alterado fora dos campos aprovados' unless old_vet_input == new_vet_input && municipality_field == { 'type' => 'string', 'pattern' => '^[0-9]{7}$' }

human_filters = %w[disease year month sex ageBand municipalityCode districtCode ufCode regionCode].to_set
(human_queries + %w[/api/v1/epidemiology/region /api/v1/epidemiology/state /api/v1/epidemiology/export]).each do |path|
  params = contract.dig('paths', path, 'get', 'parameters')
  query = params.select { |item| item['in'] == 'query' }.map { |item| item['name'] }.to_set
  expected = path.end_with?('/export') ? human_filters + ['geography'] : human_filters
  abort "#{path}: filtros divergentes" unless query == expected
end
csv_exports.each do |path|
  params = contract.dig('paths', path, 'get', 'parameters')
  abort "#{path}: If-Match é obrigatório" unless params.any? { |p| p['in'] == 'header' && p['name'] == 'If-Match' && p['required'] == true }
end
%w[/api/v1/animal/epidemiology/summary /api/v1/animal/epidemiology/municipalities /api/v1/animal/epidemiology/export].each do |path|
  params = contract.dig('paths', path, 'get', 'parameters')
  abort "#{path}: filtros animais divergentes" unless params.select { |p| p['in'] == 'query' }.map { |p| p['name'] }.to_set == %w[sourceDataset competence speciesCode].to_set
end
abort 'Falta fingerprint da consulta humana' unless new_schemas.dig('AnalyticsResult', 'properties', 'publicationFingerprint')
abort 'Falta disponibilidade mensal por doença e ano' unless new_schemas.dig('HumanMetadata', 'properties', 'availableMonthsByDiseaseAndYear')
access = new_schemas.fetch('AccessRequest')
requested = access.dig('properties', 'requestedPermissions')
abort 'Solicitação pública exige acesso humano, animal ou ambos' unless requested&.dig('minItems') == 1 && requested&.dig('maxItems') == 2 && requested&.dig('uniqueItems') == true && requested.dig('items', 'enum').to_set == %w[map.human.view map.animal.view].to_set
abort 'Solicitação pública não pode escolher papel' if access.fetch('properties').key?('requestedRole')
document = new_schemas.fetch('RichDocument')
abort 'Documento rico deve exigir schemaVersion 1' unless document.dig('properties', 'schemaVersion', 'const') == 1
abort 'Documento rico deve bloquear propriedades desconhecidas' unless document['additionalProperties'] == false && new_schemas.dig('RichNode', 'additionalProperties') == false && new_schemas.dig('RichMark', 'additionalProperties') == false
abort 'Label e Caption de imagem devem estar descritos' unless %w[label caption assetId].all? { |field| new_schemas.dig('RichNode', 'properties', 'attrs', 'properties', field) }
image_rule = new_schemas.dig('RichNode', 'allOf')&.find { |rule| rule.dig('if', 'properties', 'type', 'const') == 'image' }
abort 'Imagem requer referência, label, caption, descrição e crédito' unless image_rule && %w[assetId label caption alt credit].to_set.subset?(Array(image_rule.dig('then', 'properties', 'attrs', 'required')).to_set)
public_post = new_schemas.fetch('PublicPost')
abort 'PublicPost deve expor apenas campos públicos aprovados' unless public_post.fetch('properties').keys.to_set == %w[id slug title summary subtitle coverAssetId content publishedAt].to_set && public_post['additionalProperties'] == false && public_post.dig('properties', 'content', '$ref') == '#/components/schemas/RichDocument'
abort 'Página pública deve conter PublicPost' unless new_schemas.dig('PublicPostPage', 'properties', 'items', 'items', '$ref') == '#/components/schemas/PublicPost'
public_response = ->(path) { contract.dig('paths', path, 'get', 'responses', '200', 'content', 'application/json', 'schema') }
abort 'Listagem pública deve usar PublicPostPage' unless public_response.call('/api/public/posts')['$ref'] == '#/components/schemas/PublicPostPage'
abort 'Detalhe público deve usar PublicPost' unless public_response.call('/api/public/posts/{slug}')['$ref'] == '#/components/schemas/PublicPost'
abort 'Busca pública deve usar PublicPost' unless public_response.call('/api/public/search').dig('properties', 'posts', 'items', '$ref') == '#/components/schemas/PublicPost'
tracking = contract.dig('paths', '/api/public/access-requests/status', 'get', 'responses', '200', 'content', 'application/json', 'schema', '$ref')
abort 'Acompanhamento público deve usar schema sanitizado' unless tracking == '#/components/schemas/PublicAccessRequestTracking'
abort 'A decisão administrativa exige step-up' unless contract.dig('paths', '/api/v1/access-requests/{requestId}/decision', 'post', 'parameters').any? { |p| p['name'] == 'X-Step-Up-Proof' && p['in'] == 'header' && p['required'] }
info_unchanged_keys = historical['info'].keys - %w[version description]
abort 'Info do documento v1.7 só pode alterar version e description em relação à base' unless info_unchanged_keys == (contract['info'].keys - %w[version description]) && info_unchanged_keys.all? { |key| historical['info'][key] == contract['info'][key] }
historical_by_key = historical_ops.to_h { |operation| [normalize_operation.call(operation), operation[2]] }
contract_by_key = contract_ops.to_h { |operation| [normalize_operation.call(operation), operation[2]] }
changed_ids = historical_by_key.keys & contract_by_key.keys.select { |key| historical_by_key[key] != contract_by_key[key] }
abort "operationIds da base RFC v1.6 foram alterados: #{changed_ids.inspect}" unless changed_ids.empty?

contract_keys = contract_ops.map { |method, path, _id, _tags| [method, normalized_path(path)] }.to_set
backend_keys = backend_ops.map { |method, path, _id, _tags| [method, normalized_path(path)] }.to_set
contract_only = contract_keys - backend_keys
abort "Operações contratuais ausentes do inventário Java: #{contract_only.to_a.sort.inspect}" unless contract_only.empty?

expected = YAML.load_file(File.join(ROOT, 'contracts/comparison/backend-only-operations.yml'), aliases: true)
expected_keys = expected.map do |entry|
  required = %w[method path rfc_refs disposition reason]
  abort "Cada diferença backend-only precisa de #{required.join(', ')}" unless entry.is_a?(Hash) && required.all? { |field| entry[field] }
  abort "Referências RFC inválidas para #{entry['path']}" unless entry['rfc_refs'].all? { |ref| ref.match?(/\A(?:(?:P|T)-\d{2}|DT-\d{2})\z/) }
  abort "Decisão não revisada para #{entry['path']}" unless entry['disposition'] == 'implementation-route-not-specified'
  abort "Justificativa pouco específica para #{entry['path']}" if entry['reason'].length < 60
  [entry['method'].upcase, normalized_path(entry['path'])]
end
RFC_TEXT = File.read(File.join(ROOT, 'RFC_NSS_v1_7_Sistema_Completo/RFC_NSS_v1_7_Completo.md'))
expected.each do |entry|
  entry['rfc_refs'].each do |reference|
    abort "#{entry['path']}: seção #{reference} não existe na RFC v1.7" unless RFC_TEXT.include?("## #{reference}")
  end
end
abort 'Diferenças Java-only precisam de justificativas específicas por rota' unless expected.map { |entry| entry['reason'] }.uniq.size == expected.size
abort 'Diferenças backend-only duplicadas na classificação' unless expected_keys.uniq.size == expected_keys.size
actual_backend_only = backend_keys - contract_keys
unless actual_backend_only == expected_keys.to_set
  added = (actual_backend_only - expected_keys.to_set).to_a.sort
  stale = (expected_keys.to_set - actual_backend_only).to_a.sort
  abort "Diferenças contrato/backend mudaram. Sem classificação: #{added.inspect}; classificação obsoleta: #{stale.inspect}"
end

# v1.7 contract requirements traced to RFC NSS v1.7 (T-04, T-05 and DEC-ESP-01).
schemas = contract.dig('components', 'schemas')
vet_input = schemas&.dig('VetNotificationInput', 'properties', 'notificationMunicipalityIbge')
abort 'RFC v1.7 T-04: VetNotificationInput precisa do código IBGE do município de notificação' unless vet_input&.dig('pattern') == '^[0-9]{7}$'
backend_vet_field = backend.dig('components', 'schemas', 'VetNotificationInput', 'properties', 'notificationMunicipalityIbge')
abort 'Inventário Java não registra o município de notificação veterinária' unless backend_vet_field&.dig('pattern') == '^[0-9]{7}$'
activity = contract.dig('paths', '/api/v1/me/activity', 'get')
abort 'RFC v1.7 T-05: falta GET /api/v1/me/activity' unless activity
abort 'O endpoint T-05 deve permanecer apenas GET /api/v1/me/activity' unless contract.dig('paths', '/api/v1/me/activity').keys == ['get']
expected_activity = {
  'tags' => ['Auditoria'],
  'summary' => 'Consultar atividade sanitizada da própria conta',
  'description' => 'A identidade é sempre do principal autenticado. Retorna somente eventos próprios sanitizados; nunca expõe hash, token ou IP. Conforme RFC NSS v1.7, T-05.',
  'operationId' => 'GET_api_v1_me_activity',
  'responses' => {
    '200' => { 'description' => 'Atividade própria sanitizada', 'content' => { 'application/json' => { 'schema' => { '$ref' => '#/components/schemas/ActivityPage' } } } },
    '401' => { '$ref' => '#/components/responses/Error401' }
  },
  'security' => [{ 'BearerJWT' => [] }]
}
abort 'Operação T-05 diverge do delta v1.7 aprovado' unless activity == expected_activity
expected_activity_page = {
  'type' => 'object',
  'properties' => {
    'items' => { 'type' => 'array', 'items' => { 'type' => 'object', 'description' => 'Evento próprio sanitizado; campos sensíveis de autenticação e rede são excluídos.', 'properties' => { 'action' => { 'type' => 'string' }, 'occurredAt' => { 'type' => 'string', 'format' => 'date-time' } }, 'required' => %w[action occurredAt] } },
    'page' => { 'type' => 'integer', 'minimum' => 0 },
    'size' => { 'type' => 'integer', 'minimum' => 1 },
    'totalElements' => { 'type' => 'integer', 'minimum' => 0 },
    'totalPages' => { 'type' => 'integer', 'minimum' => 0 },
    'hasNext' => { 'type' => 'boolean' }
  },
  'required' => %w[items page size totalElements totalPages hasNext]
}
abort 'ActivityPage diverge do schema mínimo sanitizado aprovado' unless schemas['ActivityPage'] == expected_activity_page

# Revert the explicitly approved implementation additions and prove the RFC v1.6 baseline is intact.
normalized_contract = Marshal.load(Marshal.dump(contract))
normalized_contract['info'] = Marshal.load(Marshal.dump(historical['info']))
approved_new_operations.each do |method, normalized|
  next if normalized == '/api/v1/me/activity'
  path = normalized
  candidates = normalized_contract['paths'].keys.select { |candidate| normalized_path(candidate) == normalized }
  candidates.each do |candidate|
    normalized_contract['paths'][candidate].delete(method.downcase)
    normalized_contract['paths'].delete(candidate) if normalized_contract['paths'][candidate].empty?
  end
end
approved_removed_operations.each do |method, path|
  normalized_contract['paths'][path] = Marshal.load(Marshal.dump(historical.dig('paths', path)))
end
normalized_contract['paths'].delete('/api/v1/me/activity')
historical_components = historical.fetch('components')
normalized_contract['components'] = Marshal.load(Marshal.dump(historical_components))
normalized_contract['paths'].each do |path, item|
  old_item = historical.dig('paths', path)
  next unless old_item
  item.each_key do |method|
    item[method] = Marshal.load(Marshal.dump(old_item[method])) if old_item.key?(method)
  end
end
unless normalized_contract == historical
  abort "OpenAPI v1.7 contém alteração estrutural fora dos deltas aprovados sobre a base v1.6: #{difference_paths(normalized_contract, historical).first(12).inspect}"
end
animal = schemas&.dig('AnimalEpidemiology', 'properties')
abort 'RFC v1.7 DEC-ESP-01: serving animal deve ser apenas por município de notificação' unless animal&.dig('geographicBasis', 'const') == 'NOTIFICATION_MUNICIPALITY' && animal&.dig('geographicLevel', 'const') == 'MUNICIPALITY'
animal_item = schemas&.dig('AnimalMunicipalityItem', 'properties')
abort 'Serving animal não pode incluir agregações de bairro/distrito' unless animal_item&.keys&.sort == %w[municipalityIbgeCode municipalityName notificationsTotal].sort
abort 'API animal não pode publicar rotas de distrito/bairro' if contract.fetch('paths').keys.any? { |path| path.match?(%r{\A/api/v1/animal/epidemiology/(?:districts|neighborhoods)\z}) }
[[contract, CONTRACT_PATH], [backend, BACKEND_PATH]].each do |document, source|
  %w[/api/v1/epidemiology/export /api/v1/animal/epidemiology/export].each do |path|
    response = document.dig('paths', path, 'get', 'responses', '200', 'content')
    abort "#{source}: #{path} precisa retornar text/csv" unless response&.key?('text/csv')
  end
end

# Every OpenAPI tag must have a live, unique mapping to a domain explanation.
mappings = File.read(File.join(ROOT, DOMAIN_INDEX)).lines.filter_map do |line|
  match = line.match(/^\|\s*([^|]+?)\s*\|\s*\[([^\]]+)\]\(([^)]+)\)\s*\|$/)
  [match[1], match[3]] if match
end
abort 'Tags OpenAPI duplicadas no índice de domínios' unless mappings.map(&:first).uniq.size == mappings.size
mapping = mappings.to_h
all_tags = contract.fetch('tags').map { |tag| tag.fetch('name') }.to_set
declared_tags = contract_ops.flat_map(&:last).to_set
undeclared_tags = (declared_tags - all_tags).to_a.sort
abort "Tags usadas por operações mas ausentes de components.tags: #{undeclared_tags.inspect}" unless undeclared_tags.empty?
missing_tags = (all_tags - mapping.keys.to_set).to_a.sort
abort "Tags sem documento de domínio: #{missing_tags.inspect}" unless missing_tags.empty?
document_operations = Hash.new { |hash, key| hash[key] = Set.new }
contract_ops.each do |_method, _path, operation_id, tags|
  tags.each do |tag|
    relative = mapping.fetch(tag)
    absolute = File.expand_path(File.join('contracts', relative), ROOT)
    abort "#{operation_id}: documento inexistente para tag #{tag}: #{relative}" unless absolute.start_with?(File.join(ROOT, 'contracts')) && File.file?(absolute)
    document_operations[relative] << operation_id
  end
end
document_operations.each do |relative, expected_ids|
  text = File.read(File.join(ROOT, 'contracts', relative))
  marker = text.match(/<!-- openapi-operationIds: ([^>]*) -->/)
  abort "#{relative}: falta marcador openapi-operationIds" unless marker
  actual_ids = marker[1].split(',').map(&:strip).reject(&:empty?).to_set
  abort "#{relative}: operationIds fora de sincronia; faltam #{(expected_ids - actual_ids).to_a.sort.inspect}, obsoletos #{(actual_ids - expected_ids).to_a.sort.inspect}" unless actual_ids == expected_ids
end

link_files = Dir.glob(File.join(ROOT, 'contracts/**/*.md')) + %w[README.md runbooks/deploy-v1.md].map { |path| File.join(ROOT, path) }
link_files.each do |markdown|
  File.read(markdown).scan(/!?\[[^\]]*\]\(([^)]+)\)/).flatten.each do |target|
    target = target.split(/[ #]/, 2).first
    next if target.nil? || target.empty? || target.start_with?('#') || target.match?(%r{\A[a-z][a-z0-9+.-]*:}i)
    resolved = File.expand_path(target, File.dirname(markdown))
    abort "Link local quebrado em #{markdown.delete_prefix("#{ROOT}/")}: #{target}" unless resolved.start_with?(ROOT) && File.exist?(resolved)
  end
end

abort 'O caminho histórico antigo ainda existe; mover para contracts/historical/' if File.exist?(File.join(ROOT, 'contracts/openapi-nss-v1.6-rfc.yaml'))
abort 'O caminho backend anterior ainda existe; usar nome de inventário comparativo' if File.exist?(File.join(ROOT, 'contracts/openapi-nss-v1.7-backend.yaml'))
puts "OpenAPI v1.6 base: #{historical_ops.size} operações preservadas; v1.7: #{contract_ops.size}; inventário Java: #{backend_ops.size}; #{all_tags.size} tags e operationIds sincronizadas; links, referências e invariantes RFC: OK"
unless expected.empty?
  puts 'Rotas Java-only mantidas fora do contrato porque a RFC v1.7 não fixa esses pares método/caminho:'
  expected.each do |entry|
    puts "  #{entry['method'].upcase} #{entry['path']} [#{entry['rfc_refs'].join(', ')}] — #{entry['reason']}"
  end
end
