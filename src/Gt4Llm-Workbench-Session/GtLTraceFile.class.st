"
I am a trace entry for a file or folder a step wrote, created exclusively, moved or deleted. I keep the path and the kind of change.
"
Class {
	#name : 'GtLTraceFile',
	#superclass : 'GtLTraceEntry',
	#instVars : [
		'path',
		'change'
	],
	#category : 'Gt4Llm-Workbench-Session-Trace',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Trace'
}

{ #category : 'instance creation' }
GtLTraceFile class >> path: aFileReference change: aSymbol [
	^ self new setPath: aFileReference fullName change: aSymbol
]

{ #category : 'accessing' }
GtLTraceFile >> change [
	^ change
]

{ #category : 'accessing' }
GtLTraceFile >> description [
	^ change , ' ' , path
]

{ #category : 'converting' }
GtLTraceFile >> detailDictionary [
	^ OrderedDictionary new
		at: 'change' put: change;
		at: 'path' put: path;
		yourself
]

{ #category : 'accessing' }
GtLTraceFile >> kindLabel [
	^ 'file'
]

{ #category : 'accessing' }
GtLTraceFile >> path [
	^ path
]

{ #category : 'converting' }
GtLTraceFile >> restoreDetailFrom: aDictionary [
	path := aDictionary at: 'path' ifAbsent: [ '' ].
	change := (aDictionary at: 'change' ifAbsent: [ 'written' ]) asSymbol
]

{ #category : 'initialization' }
GtLTraceFile >> setPath: aString change: aSymbol [
	path := aString.
	change := aSymbol
]
