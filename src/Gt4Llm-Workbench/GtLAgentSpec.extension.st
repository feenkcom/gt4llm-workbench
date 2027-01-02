Extension { #name : 'GtLAgentSpec' }

{ #category : '*Gt4Llm-Workbench' }
GtLAgentSpec >> folderConfiguration [
	"What configures an agent folder, an extension of the workbench image, which alone has the agent kinds: the agent kind's folder record (GtLAgentKind>>#folderRecord) and the configuration parts' records with types. What each run passes on its own is not in it, so work sessions that share a folder may differ in their model, effort, permission mode, memory or run mode."

	^ OrderedDictionary new
		at: 'agent' put: (kind ifNotNil: [ :aKind | aKind folderRecord ]);
		at: 'parts'
			put: (self configurationParts collect: [ :each | each asSpecDictionary ]) asArray;
		yourself
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentSpec >> folderConfigurationDigest [
	"The digest of my folder configuration (folderConfiguration), under the scheme GtLWorkSessionSpec class>>#configurationDigestScheme names."

	^ GtLCanonicalJson digestOf: self folderConfiguration
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentSpec >> folderConfigurationRecord [
	"What the manifest of an agent folder keeps of my folder configuration (folderConfiguration) to compare it and to name what differs (GtLAgentFolder>>#configurationDifferencesFrom:): the agent's type and its setup's type, the file and the keys of each sign-in setting with a digest of its value, a digest of the MCP delivery, whether Codex writes its hooks, and the type and a digest of each configuration part. No value and no text: nothing a person would not want in a folder kept under version control."

	| aConfiguration anAgent aRecord |
	aConfiguration := self folderConfiguration.
	aRecord := OrderedDictionary new.
	(aConfiguration at: 'agent')
		ifNotNil: [ :theAgent | 
			anAgent := theAgent.
			#('type' 'setup' 'writesHooks')
				do: [ :aKey | anAgent at: aKey ifPresent: [ :aValue | aRecord at: aKey put: aValue ] ].
			anAgent
				at: 'settingsKeys'
				ifPresent: [ :theEntries | 
					aRecord
						at: 'settingsKeys'
						put: (theEntries
								collect: [ :each | 
									{each first.
										each second.
										GtLCanonicalJson digestOf: each third} ]) asArray ].
			anAgent
				at: 'mcpDelivery'
				ifPresent: [ :aValue | aRecord at: 'mcpDelivery' put: (GtLCanonicalJson digestOf: aValue) ] ].
	^ OrderedDictionary new
		at: 'agent' put: aRecord;
		at: 'parts'
			put: ((aConfiguration at: 'parts')
					collect: [ :each | 
						OrderedDictionary new
							at: 'type' put: (each at: 'type' ifAbsent: [ 'part' ]);
							at: 'digest' put: (GtLCanonicalJson digestOf: each);
							yourself ]) asArray;
		yourself
]
