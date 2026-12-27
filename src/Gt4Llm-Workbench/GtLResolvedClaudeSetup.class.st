"
I am the Claude setup of one work session as its agent runs it: the setup together with the spec and the workbench that resolve the agent's environment.

The setup alone ({{gtClass:GtLClaudeSetup}}) knows only what it sets itself. With the resolved environment and its HOME, my Setup view names the Claude folder and the trust file (.claude.json) Claude Code really uses, also when a profile sets HOME or CLAUDE_CONFIG_DIR. The Overview of a work session and the Setup property of its header open me ({{gtMethod:GtLClaudeCodeAgentKind>>#inspectableSetupFor:in:}}).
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
