"
I am an example action that deletes a file through the host, satisfied when the file is absent.

I am the undo {{gtClass:GtLExampleWriteJsonAction}} decides for a file that did not exist before it wrote; the examples of the packages built on the core use me too.
"
Class {
	#name : 'GtLExampleDeleteFileAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLExampleDeleteFileAction class >> file: aLocation [
	^ self with: {#file -> aLocation} asDictionary
]

{ #category : 'declaring' }
GtLExampleDeleteFileAction class >> jsonType [
	^ 'file.delete'
]

{ #category : 'declaring' }
GtLExampleDeleteFileAction class >> parameters [
	^ {GtLActionParameter named: #file kind: #location}
]

{ #category : 'running' }
GtLExampleDeleteFileAction >> checkIn: aContext [
	^ (aContext host exists: (aContext fileAt: (self at: #file)))
		ifTrue: [ GtLCheckResult needed: 'it exists' ]
		ifFalse: [ GtLCheckResult satisfied: 'it is absent' ]
]

{ #category : 'accessing' }
GtLExampleDeleteFileAction >> label [
	^ 'Delete ' , (self at: #file) printString
]

{ #category : 'running' }
GtLExampleDeleteFileAction >> performIn: aContext [
	aContext host deleteTree: (aContext fileAt: (self at: #file))
]
