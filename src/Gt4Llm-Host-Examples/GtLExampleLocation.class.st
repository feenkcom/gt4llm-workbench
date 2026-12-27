"
I am a location for the host examples: the name of a root of the host and a path in it.

{{gtMethod:GtLHost>>#fileAt:}} needs only these two from a location (it resolves the root among the host's roots), so I stand in for the location record of the operation core, which the host package does not know. {{gtClass:GtLHostExamples}} makes me with its location:path: helper.
"
Class {
	#name : 'GtLExampleLocation',
	#superclass : 'Object',
	#instVars : [
		'root',
		'path'
	],
	#category : 'Gt4Llm-Host-Examples-Support',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLExampleLocation class >> root: aRoot path: aPath [
	^ self new setRoot: aRoot path: aPath
]

{ #category : 'accessing' }
GtLExampleLocation >> path [
	^ path
]

{ #category : 'printing' }
GtLExampleLocation >> printOn: aStream [
	aStream
		nextPutAll: root;
		nextPut: $:;
		nextPutAll: path
]

{ #category : 'accessing' }
GtLExampleLocation >> root [
	^ root
]

{ #category : 'initialization' }
GtLExampleLocation >> setRoot: aRoot path: aPath [
	root := aRoot.
	path := aPath
]
