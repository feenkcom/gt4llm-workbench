"
I name the environment variables an agent gets and where each value comes from (inherited from the manager, or a literal). Values are resolved at launch and never written into descriptors.
"
Class {
	#name : 'GtLAgentEnvironment',
	#superclass : 'GtLWorkbenchStrategy',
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
