"
I am a place on a host as records hold it: a root name and a relative path with slashes.

Records, plans and journals never hold machine paths, so a plan reads the same on another machine and after a move. An empty path names the root itself; {{gtMethod:GtLLocation>>#/}} goes one level down. Only the operation environment turns me into a file ({{gtMethod:GtLOperationEnvironment>>#fileAt:}}, which a step reaches through {{gtMethod:GtLStepContext>>#fileAt:}}): it names the folder of my root, and the host resolves my path under it ({{gtMethod:GtLHost>>#resolve:in:}}); a root the environment does not name is refused. The host's canonical key of the file ({{gtMethod:GtLHost>>#canonicalKeyOf:}}) is the resource key that steps claim one at a time ({{gtMethod:GtLOperationRunner>>#critical:during:}}).
"
Class {
	#name : 'GtLLocation',
	#superclass : 'Object',
	#instVars : [
		'root',
		'path'
	],
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'instance creation' }
GtLLocation class >> fromRecord: aDictionary [
	^ self root: (aDictionary at: 'root') path: (aDictionary at: 'path')
]

{ #category : 'instance creation' }
GtLLocation class >> root: aName path: aPath [
	^ self new setRoot: aName path: aPath
]

{ #category : 'navigating' }
GtLLocation >> / aName [
	^ self class
		root: root
		path: (path isEmpty ifTrue: [ aName ] ifFalse: [ path , '/' , aName ])
]

{ #category : 'comparing' }
GtLLocation >> = anObject [
	^ self class = anObject class and: [ root = anObject root and: [ path = anObject path ] ]
]

{ #category : 'converting' }
GtLLocation >> asRecord [
	^ OrderedDictionary new
		at: 'path' put: path;
		at: 'root' put: root;
		yourself
]

{ #category : 'accessing' }
GtLLocation >> basename [
	^ (path splitOn: $/) last
]

{ #category : 'comparing' }
GtLLocation >> hash [
	^ root hash bitXor: path hash
]

{ #category : 'accessing' }
GtLLocation >> path [
	^ path
]

{ #category : 'printing' }
GtLLocation >> printOn: aStream [
	aStream nextPut: $<; nextPutAll: root; nextPutAll: '>/'; nextPutAll: path
]

{ #category : 'accessing' }
GtLLocation >> root [
	^ root
]

{ #category : 'initialization' }
GtLLocation >> setRoot: aName path: aPath [
	root := aName.
	path := aPath
]
