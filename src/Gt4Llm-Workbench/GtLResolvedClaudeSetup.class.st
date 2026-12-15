"
I am a Claude setup as the agent of one work session runs it: the setup with the spec and workbench that resolve the agent's environment, so my Setup view names the Claude folder and the trust file Claude Code uses, also when a profile sets HOME or CLAUDE_CONFIG_DIR. A work session's Overview and header open me; the setup alone shows only what it sets itself.
"
Class {
	#name : 'GtLResolvedClaudeSetup',
	#superclass : 'Object',
	#instVars : [
		'setup',
		'spec',
		'workbench'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLResolvedClaudeSetup class >> setup: aClaudeSetup spec: aSpec workbench: aWorkbench [
	^ self new
		setSetup: aClaudeSetup
		spec: aSpec
		workbench: aWorkbench
]

{ #category : 'views' }
GtLResolvedClaudeSetup >> gtModelsFor: aView [
	<gtView>
	^ aView forward
		title: 'Models';
		priority: 10;
		object: [ setup ];
		view: #gtModelsFor:
]

{ #category : 'views' }
GtLResolvedClaudeSetup >> gtSetupFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Setup';
		priority: 5;
		question: 'What does Claude Code of this work session get: the Claude folder and trust file it uses, the Claude settings the workbench writes into the agent folder, and the variables set, inherited or removed?';
		items: [ self setupRows ];
		column: 'Part'
			text: [ :each | each first ]
			width: 185;
		column: 'Value' text: [ :each | each second ];
		send: [ :each | each third ifNil: [ each second ] ]
]

{ #category : 'printing' }
GtLResolvedClaudeSetup >> printOn: aStream [
	aStream nextPutAll: (spec agentKind setupShortTextFor: spec in: workbench)
]

{ #category : 'initialization' }
GtLResolvedClaudeSetup >> setSetup: aClaudeSetup spec: aSpec workbench: aWorkbench [
	setup := aClaudeSetup.
	spec := aSpec.
	workbench := aWorkbench
]

{ #category : 'accessing' }
GtLResolvedClaudeSetup >> setup [
	^ setup
]

{ #category : 'views' }
GtLResolvedClaudeSetup >> setupRows [
	"Part, value, object, with the environment the agent of the work session is resolved with and its HOME."

	| anEnvironment |
	anEnvironment := workbench resolvedAgentEnvironmentFor: spec.
	^ setup setupRowsIn: anEnvironment home: (workbench agentHomeIn: anEnvironment)
]
