"
I am an example action that writes a JSON file through the host, satisfied when the file holds these contents already.

My undo is decided before I write, from what is there ({{gtMethod:GtLExampleWriteJsonAction>>#compensationIn:}}): a {{gtClass:GtLExampleDeleteFileAction}} when the file was absent, otherwise a {{gtClass:GtLExampleRestoreJsonAction}} that writes back its earlier contents unless a later write changed the file. My contents may be an output reference to an earlier step.

{{gtClass:GtLOperationJournalExamples}}, {{gtClass:GtLOperationPlanExamples}}, {{gtClass:GtLOperationRunnerExamples}}, {{gtClass:GtLOperationUndoExamples}} and the examples of a consumer use me.
"
Class {
	#name : 'GtLExampleWriteJsonAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLExampleWriteJsonAction class >> file: aLocation contents: aDictionary [
	^ self with: {#file -> aLocation. #contents -> aDictionary} asDictionary
]

{ #category : 'declaring' }
GtLExampleWriteJsonAction class >> jsonType [
	^ 'file.writeJson'
]

{ #category : 'declaring' }
GtLExampleWriteJsonAction class >> parameters [
	^ {GtLParameter named: #file kind: #location.
		GtLParameter named: #contents kind: #json}
]

{ #category : 'running' }
GtLExampleWriteJsonAction >> checkIn: aStep [
	^ (GtLJson
		write: ((aStep host readJson: (aStep fileAt: (self at: #file)))
				ifNil: [ ^ GtLCheck needed: 'absent' ]))
		= (GtLJson write: (self valueOf: #contents in: aStep))
		ifTrue: [ GtLCheck satisfied: 'it holds these contents already' ]
		ifFalse: [ GtLCheck needed: 'it holds other contents' ]
]

{ #category : 'running' }
GtLExampleWriteJsonAction >> compensationIn: aStep [
	^ (aStep host readJson: (aStep fileAt: (self at: #file)))
		ifNil: [ GtLExampleDeleteFileAction file: (self at: #file) ]
		ifNotNil: [ :thePrevious | 
			GtLExampleRestoreJsonAction
				file: (self at: #file)
				contents: thePrevious
				unlessChangedFrom: (GtLJson digestOf: (self valueOf: #contents in: aStep)) ]
]

{ #category : 'accessing' }
GtLExampleWriteJsonAction >> label [
	^ 'Write ' , (self at: #file) printString
]

{ #category : 'running' }
GtLExampleWriteJsonAction >> performIn: aStep [
	aStep host
		writeJson: (self valueOf: #contents in: aStep)
		to: (aStep fileAt: (self at: #file))
]
