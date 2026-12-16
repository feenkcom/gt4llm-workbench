"
I am a sign-in type of Codex: which Codex home (CODEX_HOME) it uses, by default the user's ~/.codex, and whether the workbench chooses its model and effort. My subclasses are the types a workbench offers through its setting codexSignInTypes; a Bedrock type would be one more subclass, with its own variables and keys.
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
GtLCodexSetup >> shellPrefixWith: theEntries [
	"env with the Codex home and theEntries."

	| theWords |
	theWords := (codexHome
			ifNil: [ #() ]
			ifNotNil: [ :aPath | {'CODEX_HOME=' , (GtLCommand shellQuoted: aPath)} ])
			, (theEntries asArray
					collect: [ :each | each key , '=' , (GtLCommand shellQuoted: each value) ]).
	theWords ifEmpty: [ ^ '' ].
	^ 'env ' , (' ' join: theWords) , ' '
]

{ #category : 'converting' }
GtLCodexSetup >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'codexHome' put: codexHome
]
