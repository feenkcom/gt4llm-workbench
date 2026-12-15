"
I am a sign-in type of Codex: which Codex home (CODEX_HOME) it uses, by default the user's ~/.codex, and whether the workbench chooses its model and effort. My subclasses are the types a workbench offers through its setting codexSignInTypes; a Bedrock type would be one more subclass, with its own variables and keys.
"
Class {
	#name : 'GtLCodexSetup',
	#superclass : 'GtLWorkbenchStrategy',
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

{ #category : 'sign-in types' }
GtLCodexSetup class >> offerSettingName [
	"How settings.json names me in the setting codexSignInTypes."

	^ self new formChoice asString
]

{ #category : 'sign-in types' }
GtLCodexSetup class >> signInTypeAliases [
	"Older names of my type in the setting codexSignInTypes and in the choice edits, which still mean me: my older JSON types."

	^ self jsonTypeAliases collect: [ :each | each asSymbol ]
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
	codexHome := (aPathOrNil isNil or: [ aPathOrNil trimBoth isEmpty ])
			ifFalse: [ aPathOrNil trimBoth ]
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
GtLCodexSetup >> formChoice [
	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLCodexSetup >> formSummary [
	"How the Codex section sums me up."

	^ self shortLabel , ' · ' , (codexHome ifNil: [ '~/.codex' ])
]

{ #category : 'accessing' }
GtLCodexSetup >> label [
	^ self class formLabel
]

{ #category : 'validating' }
GtLCodexSetup >> notesIn: aWorkbench folder: anAgentFolderOrNil [
	^ #()
]

{ #category : 'testing' }
GtLCodexSetup >> offersLogin [
	^ false
]

{ #category : 'accessing' }
GtLCodexSetup >> originLabel [
	^ 'Codex sign-in type (' , self shortLabel , ')'
]

{ #category : 'testing' }
GtLCodexSetup >> passesModelSettings [
	"Whether the workbench passes the model and the reasoning effort, or leaves them to the Codex home's config.toml."

	^ true
]

{ #category : 'validating' }
GtLCodexSetup >> problemsFor: aContext [
	(codexHome notNil and: [ (codexHome beginsWith: '/') not ])
		ifTrue: [ ^ {'the Codex home must be an absolute path: ' , codexHome} ].
	^ #()
]

{ #category : 'converting' }
GtLCodexSetup >> readSpecParameters: aDictionary [
	codexHome := self string: 'codexHome' in: aDictionary
]

{ #category : 'environment' }
GtLCodexSetup >> shellPrefix [
	"What runs Codex outside a wrapper (a resume line, a login): env with the Codex home."

	^ codexHome
		ifNil: [ '' ]
		ifNotNil: [ :aPath | 'env CODEX_HOME=' , (GtLCommand shellQuoted: aPath) , ' ' ]
]

{ #category : 'accessing' }
GtLCodexSetup >> shortLabel [
	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLCodexSetup >> summaryText [
	^ self label , ', Codex home ' , (codexHome ifNil: [ '~/.codex' ])
]

{ #category : 'converting' }
GtLCodexSetup >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'codexHome' put: codexHome
]
