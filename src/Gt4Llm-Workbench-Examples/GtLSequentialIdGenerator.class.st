"
I am an id generator for examples that makes predictable ids from one counter.

I stand for the {{gtClass:GtLIdGenerator}} of the workbench environment, which makes random and time-based ids. My conversation ids ({{gtMethod:GtLSequentialIdGenerator>>#newConversationId}}), launch ids (`run001`, {{gtMethod:GtLSequentialIdGenerator>>#newLaunchId}}) and short ids (`0001`, {{gtMethod:GtLSequentialIdGenerator>>#newShortId}}) count up, and a session's name suffix is a short id without the time ({{gtMethod:GtLSequentialIdGenerator>>#newSessionSuffixAt:}}). So an example can name the folders, runs and conversations it expects. I am the id generator of the examples' fake environment ({{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:host:}}), so every workbench example that names a session or a run depends on my order.
"
Class {
	#name : 'GtLSequentialIdGenerator',
	#superclass : 'GtLIdGenerator',
	#instVars : [
		'counter'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'initialization' }
GtLSequentialIdGenerator >> initialize [
	super initialize.
	counter := 0
]

{ #category : 'generating' }
GtLSequentialIdGenerator >> newConversationId [
	^ '00000000-0000-4000-8000-' , (self next printPaddedWith: $0 to: 12)
]

{ #category : 'generating' }
GtLSequentialIdGenerator >> newLaunchId [
	^ 'run' , (self next printPaddedWith: $0 to: 3)
]

{ #category : 'accessing' }
GtLSequentialIdGenerator >> newSessionSuffixAt: aDateAndTime [
	"Examples pin session names: mine stay session-0001, without the minute."

	^ self newShortId
]

{ #category : 'generating' }
GtLSequentialIdGenerator >> newShortId [
	^ self next printPaddedWith: $0 to: 4
]

{ #category : 'generating' }
GtLSequentialIdGenerator >> next [
	^ counter := counter + 1
]
