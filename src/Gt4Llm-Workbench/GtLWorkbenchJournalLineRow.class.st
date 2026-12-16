"
I am one line of a journal as the workbench's Journal view shows it: the line, a JSON object of a work session's journal or of the workbench's own, with the name of its work session. GtLWorkbenchJournalProblemRow answers the same for a line that could not be read or written.
"
Class {
	#name : 'GtLWorkbenchJournalLineRow',
	#superclass : 'Object',
	#instVars : [
		'workSessionName',
		'line'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'instance creation' }
GtLWorkbenchJournalLineRow class >> workSessionName: aName line: aDictionary [
	^ self new setWorkSessionName: aName line: aDictionary
]

{ #category : 'accessing' }
GtLWorkbenchJournalLineRow >> eventText [
	^ line at: 'event'
]

{ #category : 'accessing' }
GtLWorkbenchJournalLineRow >> objectToOpen [
	^ line
]

{ #category : 'accessing' }
GtLWorkbenchJournalLineRow >> operationText [
	^ (line at: 'operation' ifAbsent: [ nil ])
		ifNil: [ 'monitor' ]
		ifNotNil: [ line at: 'kind' ]
]

{ #category : 'printing' }
GtLWorkbenchJournalLineRow >> printOn: aStream [
	aStream
		nextPutAll: workSessionName;
		nextPutAll: ': ';
		nextPutAll: self eventText asString
]

{ #category : 'initialization' }
GtLWorkbenchJournalLineRow >> setWorkSessionName: aName line: aDictionary [
	workSessionName := aName.
	line := aDictionary
]

{ #category : 'accessing' }
GtLWorkbenchJournalLineRow >> timeText [
	^ (GtLTraceEntry timeFrom: (line at: 'time' ifAbsent: [ nil ]))
		ifNil: [ '' ]
		ifNotNil: [ :aTime | 
			| aLocalTime |
			aLocalTime := aTime asLocal.
			aLocalTime asDate yyyymmdd , ' ' , aLocalTime asTime print24 ]
]

{ #category : 'accessing' }
GtLWorkbenchJournalLineRow >> whatText [
	^ GtLWorkSessionJournal whatOf: line
]

{ #category : 'accessing' }
GtLWorkbenchJournalLineRow >> workSessionName [
	^ workSessionName
]
