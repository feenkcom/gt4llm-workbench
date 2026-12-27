"
I am what the listWorkSessions, shutdownWorkSessions and deleteUnusedWorkSessions tools answer: the summaries of several work sessions ({{gtClass:GtLWorkSessionSummary}}).

My Summaries view shows what the agent learns of each session as a table; the agent reads the same data as JSON, through my Magritte descriptions.
"
Class {
	#name : 'GtLWorkSessionSummaries',
	#superclass : 'Object',
	#instVars : [
		'summaries'
	],
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
}

{ #category : 'instance creation' }
GtLWorkSessionSummaries class >> of: aCollectionOfWorkSessions [
	^ self new
		setSummaries: (aCollectionOfWorkSessions collect: [ :each | GtLWorkSessionSummary of: each ])
				asArray
]

{ #category : 'gt-extensions' }
GtLWorkSessionSummaries >> gtSummariesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summaries';
		priority: 10;
		question: 'What does the controlling agent learn about each work session?';
		items: [ summaries ];
		column: 'Title'
			text: [ :each | each title ]
			width: 160;
		column: 'Status'
			text: [ :each | each status ]
			width: 200;
		column: 'Agent'
			text: [ :each | each agentState ]
			width: 100;
		column: 'Last answer' text: [ :each | each lastAnswer ifNil: [ '' ] ]
]

{ #category : 'magritte' }
GtLWorkSessionSummaries >> llmRawDataViewFor: aDataView [
	<gtLlmDataView>
	^ aDataView magritteObject: [ self ]
]

{ #category : 'printing' }
GtLWorkSessionSummaries >> printOn: aStream [
	aStream
		print: summaries size;
		nextPutAll: ' work session summaries'
]

{ #category : 'initialization' }
GtLWorkSessionSummaries >> setSummaries: anArray [
	summaries := anArray
]

{ #category : 'accessing' }
GtLWorkSessionSummaries >> summaries [
	^ summaries
]

{ #category : 'magritte' }
GtLWorkSessionSummaries >> summariesDescription [
	<magritteDescription>
	^ MAToManyRelationDescription new
		label: 'Work sessions';
		accessor: #summaries;
		classes: {GtLWorkSessionSummary};
		beRequired
]
