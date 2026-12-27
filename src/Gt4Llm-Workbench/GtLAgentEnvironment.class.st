"
I am the environment variables that an agent gets, as a spec or a profile names them.

Each one is inherited from the workbench image ({{gtMethod:GtLAgentEnvironment>>#inherit:}}) or a literal value ({{gtMethod:GtLAgentEnvironment>>#at:literal:}}).

I hold names and sources: an inherited value is read only at launch and never written into a descriptor or a profile. {{gtMethod:GtLWorkbench>>#resolvedAgentEnvironmentFor:}} resolves me, adding the variables of the agent kind's setup and settings, of the MCP servers and the agent's HOME. A literal whose name looks like a secret (it contains TOKEN or KEY) is a problem of the request: name it as inherited instead.
"
Class {
	#name : 'GtLAgentEnvironment',
	#superclass : 'GtLTypedRecord',
	#instVars : [
		'variables'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'persistence' }
GtLAgentEnvironment class >> jsonRole [
	^ #agentEnvironment
]

{ #category : 'building' }
GtLAgentEnvironment >> at: aName literal: aValue [
	self variables
		at: aName
		put: (OrderedDictionary new
				at: 'source' put: 'literal';
				at: 'value' put: aValue;
				yourself)
]

{ #category : 'building' }
GtLAgentEnvironment >> inherit: aName [
	self variables
		at: aName
		put: (OrderedDictionary new
				at: 'source' put: 'inherited';
				yourself)
]

{ #category : 'accessing' }
GtLAgentEnvironment >> label [
	^ 'agent environment: ' , (', ' join: self variables keys)
]

{ #category : 'validating' }
GtLAgentEnvironment >> problemsFor: aRequest [
	^ self variables associations
		select: [ :each | 
			(each value at: 'source') = 'literal'
				and: [ (each key includesSubstring: 'TOKEN')
						or: [ each key includesSubstring: 'KEY' ] ] ]
		thenCollect: [ :each | each key , ' looks like a secret: name it as inherited instead of a literal' ]
]

{ #category : 'converting' }
GtLAgentEnvironment >> readSpecParameters: aDictionary [
	variables := (aDictionary at: 'variables' ifAbsent: [ OrderedDictionary new ])
			copy
]

{ #category : 'testing' }
GtLAgentEnvironment >> setsHomeLiterally [
	^ (self variables at: 'HOME' ifAbsent: [ nil ])
		ifNil: [ false ]
		ifNotNil: [ :aSource | (aSource at: 'source') = 'literal' ]
]

{ #category : 'accessing' }
GtLAgentEnvironment >> variables [
	^ variables ifNil: [ variables := OrderedDictionary new ]
]

{ #category : 'converting' }
GtLAgentEnvironment >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'variables' put: self variables
]
