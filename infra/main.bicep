// INPUTS: what changes per team or environment
@allowed(['dev', 'prod'])
param env string
param team string
param modelCapacity int = 20   // thousands of tokens per minute
param location string = resourceGroup().location

var foundryName = 'aif-${team}-${env}-${take(uniqueString(resourceGroup().id), 6)}'
var tags = { env: env, team: team, costcenter: 'learning' }

// 1. Foundry resource: the security, quota and cost boundary
resource foundry 'Microsoft.CognitiveServices/accounts@2025-06-01' = {
  name: foundryName
  location: location
  tags: tags
  kind: 'AIServices'
  sku: { name: 'S0' }
  identity: { type: 'SystemAssigned' }
  properties: {
    customSubDomainName: foundryName
    allowProjectManagement: true
    disableLocalAuth: true        // no API keys, identity only
    publicNetworkAccess: 'Enabled' // made private in Lab 9
  }
}

// 2. Project: where the team's agents live
resource project 'Microsoft.CognitiveServices/accounts/projects@2025-06-01' = {
  parent: foundry
  name: team
  location: location
  identity: { type: 'SystemAssigned' }
  properties: {}
}

// 3. Model: version pinned, so it changes only when you decide
resource model 'Microsoft.CognitiveServices/accounts/deployments@2025-06-01' = {
  parent: foundry
  name: 'gpt-5-mini'
  sku: { name: 'GlobalStandard', capacity: modelCapacity }
  properties: {
    model: { format: 'OpenAI', name: 'gpt-5-mini', version: '2025-08-07' }
    versionUpgradeOption: 'NoAutoUpgrade'
    raiPolicyName: 'Microsoft.DefaultV2'
  }
  dependsOn: [ project ]
}

output projectEndpoint string = 'https://${foundryName}.services.ai.azure.com/api/projects/${team}'
