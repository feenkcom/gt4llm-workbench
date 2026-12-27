"
I am a sign-in type of Codex: how Codex reaches its model, with the Codex home (CODEX_HOME) it uses.

The Codex home holds Codex's config.toml, its login (auth.json) and the rollouts its conversations are read from; it is shared by the work sessions that use it. Nil is Codex's default, ~/.codex of the agent's HOME, which {{gtMethod:GtLCodexSetup>>#completeIn:}} fills in as a full path. My subclasses are the types the workbench offers through its setting codexSignInTypes:
- {{gtClass:GtLPlainCodexSetup}}: Codex's own login in the home; the workbench passes the model and the reasoning effort
- {{gtClass:GtLCodexHomeConfigSetup}}: the home's config.toml decides the model, the effort and the provider ({{gtMethod:GtLCodexSetup>>#passesModelSettings}})

{{gtMethod:GtLCodexSetup>>#loginFor:in:}} gives the {{gtClass:GtLCodexLogin}} into the home; {{gtClass:GtLCodexHome}} reads it.
"
Class {
	#name : 'GtLCodexSetup',
	#superclass : 'GtLAgentSetup',
	#instVars : [
		'codexHome'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLCodexSetup class >> agentKindClass [
	^ GtLCodexAgentKind
]

{ #category : 'defaults' }
GtLCodexSetup class >> defaultHomeIn: anAgentHome [
	"Codex's own default, the user's Codex home."

	^ anAgentHome / '.codex'
]

{ #category : 'testing' }
GtLCodexSetup class >> isAbstract [
	^ self == GtLCodexSetup
]

{ #category : 'persistence' }
GtLCodexSetup class >> jsonRole [
	^ #codexSetup
]

{ #category : 'environment' }
GtLCodexSetup >> addVariablesTo: anAgentEnvironment [
	codexHome ifNotNil: [ anAgentEnvironment at: 'CODEX_HOME' literal: codexHome ]
]

{ #category : 'accessing' }
GtLCodexSetup >> codexHome [
	^ codexHome
]

{ #category : 'accessing' }
GtLCodexSetup >> codexHome: aPathOrNil [
	codexHome := self trimmedPathOf: aPathOrNil
]

{ #category : 'data locations' }
GtLCodexSetup >> codexHomeIn: anAgentHome [
	^ codexHome
		ifNil: [ self class defaultHomeIn: anAgentHome ]
		ifNotNil: [ :aPath | anAgentHome fileSystem referenceTo: aPath ]
]

{ #category : 'initialization' }
GtLCodexSetup >> completeIn: aWorkbench [
	codexHome
		ifNil: [ self codexHome: (self class defaultHomeIn: aWorkbench agentHome) fullName ]
]

{ #category : 'accessing' }
GtLCodexSetup >> folderNoun [
	^ 'the Codex home'
]

{ #category : 'accessing' }
GtLCodexSetup >> folderPath [
	^ codexHome
]

{ #category : 'printing' }
GtLCodexSetup >> folderSummaryText [
	^ 'Codex home ' , (codexHome ifNil: [ '~/.codex' ])
]

{ #category : 'printing' }
GtLCodexSetup >> formSummary [
	"How the Codex section sums me up."

	^ self shortLabel , ' · ' , (codexHome ifNil: [ '~/.codex' ])
]

{ #category : 'login' }
GtLCodexSetup >> loginFor: aSpec in: aWorkbench [
	"codex login with my Codex home, by the executable of aSpec's Codex; the home is shared by the work sessions that use it."

	^ GtLCodexLogin workbench: aWorkbench agentKind: aSpec agentKind
]

{ #category : 'accessing' }
GtLCodexSetup >> originNoun [
	^ 'Codex sign-in type'
]

{ #category : 'testing' }
GtLCodexSetup >> passesModelSettings [
	"Whether the workbench passes the model and the reasoning effort, or leaves them to the Codex home's config.toml."

	^ true
]

{ #category : 'converting' }
GtLCodexSetup >> readSpecParameters: aDictionary [
	codexHome := self string: 'codexHome' in: aDictionary
]

{ #category : 'environment' }
GtLCodexSetup >> shellPrefixWith: theEntries in: aShell [
	"The Codex home and theEntries set."

	^ aShell
		envPrefixOf: (codexHome ifNil: [ #() ] ifNotNil: [ :aPath | {'CODEX_HOME' -> aPath} ])
				, theEntries asArray
		removing: #()
]

{ #category : 'converting' }
GtLCodexSetup >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'codexHome' put: codexHome
]
