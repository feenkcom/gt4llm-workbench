"
I am an example action that writes a JSON file through the host, satisfied when the file holds these contents already.

My undo is decided before I write, from what is there ({{gtMethod:GtLExampleWriteJsonAction>>#undoActionIn:}}): a {{gtClass:GtLExampleDeleteFileAction}} when the file was absent, otherwise a {{gtClass:GtLExampleRestoreJsonAction}} that writes back its earlier contents unless a later write changed the file. My contents may be an output reference to an earlier step.

{{gtClass:GtLOperationJournalExamples}}, {{gtClass:GtLOperationPlanExamples}}, {{gtClass:GtLOperationRunnerExamples}}, {{gtClass:GtLOperationUndoExamples}} and the examples of a client use me.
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
	^ {GtLActionParameter named: #file kind: #location.
		GtLActionParameter named: #contents kind: #json}
]

{ #category : 'running' }
GtLExampleWriteJsonAction >> checkIn: aContext [
	^ (GtLCanonicalJson
		lineOf: ((aContext host readJson: (aContext fileAt: (self at: #file)))
				ifNil: [ ^ GtLCheckResult needed: 'absent' ]))
		= (GtLCanonicalJson lineOf: (self valueOf: #contents in: aContext))
		ifTrue: [ GtLCheckResult satisfied: 'it holds these contents already' ]
		ifFalse: [ GtLCheckResult needed: 'it holds other contents' ]
]

{ #category : 'accessing' }
GtLExampleWriteJsonAction >> label [
	^ 'Write ' , (self at: #file) printString
]

{ #category : 'running' }
GtLExampleWriteJsonAction >> performIn: aContext [
	aContext host
		writeJson: (self valueOf: #contents in: aContext)
		to: (aContext fileAt: (self at: #file))
]

{ #category : 'running' }
GtLExampleWriteJsonAction >> undoActionIn: aContext [
	^ (aContext host readJson: (aContext fileAt: (self at: #file)))
		ifNil: [ GtLExampleDeleteFileAction file: (self at: #file) ]
		ifNotNil: [ :thePrevious | 
			GtLExampleRestoreJsonAction
				file: (self at: #file)
				contents: thePrevious
				unlessChangedFrom: (GtLCanonicalJson
						digestOf: (self valueOf: #contents in: aContext)) ]
]
