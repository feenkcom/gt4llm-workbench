"
I am one problem of a work session request: the field or part I come from (source) and what is wrong (text). Create is refused while a request has problems. A problem that a refused edit left also keeps that edit with what it named (edit), for a script; its source is the label of the part, as the New session form names it.
"
Class {
	#name : 'GtLRequestProblem',
	#superclass : 'Object',
	#instVars : [
		'source',
		'text',
		'edit'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLRequestProblem class >> source: aSource text: aString [
	^ self new setSource: aSource text: aString
]

{ #category : 'instance creation' }
GtLRequestProblem class >> source: aSource text: aString edit: anEdit [
	"The problem a refused edit left: aSource is the label of the part it concerns, anEdit the edit with what it named."

	^ (self source: aSource text: aString) setEdit: anEdit
]

{ #category : 'accessing' }
GtLRequestProblem >> edit [
	"The refused edit with what it named, such as port:forService: mpc, for a script; nil for a problem of the request as it is."

	^ edit
]

{ #category : 'printing' }
GtLRequestProblem >> printOn: aStream [
	aStream
		nextPutAll: source asString;
		nextPutAll: ': ';
		nextPutAll: text
]

{ #category : 'initialization' }
GtLRequestProblem >> setEdit: anEdit [
	edit := anEdit
]

{ #category : 'initialization' }
GtLRequestProblem >> setSource: aSource text: aString [
	source := aSource.
	text := aString
]

{ #category : 'accessing' }
GtLRequestProblem >> source [
	^ source
]

{ #category : 'accessing' }
GtLRequestProblem >> text [
	^ text
]
