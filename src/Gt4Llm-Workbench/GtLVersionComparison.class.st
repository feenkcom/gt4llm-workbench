"
I compare the GT release of a work session's installation with the release of the manager image: same, older, newer or unknown (a release is unknown without the gtoolkit.yaml of its installation). The row and the Overview show me so the user sees which work sessions need an update.
"
Class {
	#name : 'GtLVersionComparison',
	#superclass : 'Object',
	#instVars : [
		'sessionRelease',
		'managerRelease'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLVersionComparison class >> session: aSessionRelease manager: aManagerRelease [
	^ self new setSession: aSessionRelease manager: aManagerRelease
]

{ #category : 'accessing' }
GtLVersionComparison >> label [
	"relationText on its own, as the list's rows show it among other parts."

	^ self relation = #unknown
		ifTrue: [ 'version unknown' ]
		ifFalse: [ self relationText ]
]

{ #category : 'accessing' }
GtLVersionComparison >> managerRelease [
	^ managerRelease
]

{ #category : 'private' }
GtLVersionComparison >> numbersOf: aRelease [
	| theNumbers |
	theNumbers := ((aRelease copyWithout: $v) substrings: '.')
			collect: [ :each | each asInteger ifNil: [ ^ nil ] ].
	^ theNumbers size = 3 ifTrue: [ theNumbers ] ifFalse: [ nil ]
]

{ #category : 'printing' }
GtLVersionComparison >> printOn: aStream [
	aStream
		nextPutAll: self relationText;
		nextPutAll: ' ('.
	sessionRelease
		ifNotNil: [ aStream
				nextPutAll: sessionRelease;
				nextPutAll: ', ' ].
	aStream
		nextPutAll: 'manager ';
		nextPutAll: (managerRelease ifNil: [ 'unknown' ]);
		nextPut: $)
]

{ #category : 'accessing' }
GtLVersionComparison >> relation [
	| theSession theManager |
	(sessionRelease isNil or: [ managerRelease isNil ]) ifTrue: [ ^ #unknown ].
	theSession := (self numbersOf: sessionRelease) ifNil: [ ^ #unknown ].
	theManager := (self numbersOf: managerRelease) ifNil: [ ^ #unknown ].
	theSession
		with: theManager
		do: [ :aMine :aTheirs | 
			aMine < aTheirs ifTrue: [ ^ #older ].
			aMine > aTheirs ifTrue: [ ^ #newer ] ].
	^ #same
]

{ #category : 'accessing' }
GtLVersionComparison >> relationText [
	"How the session's release relates to the manager's, as a value under the word Version."

	^ self relation = #unknown
		ifTrue: [ 'unknown' ]
		ifFalse: [ self relation = #same
				ifTrue: [ 'same as the manager' ]
				ifFalse: [ self relation , ' than the manager' ] ]
]

{ #category : 'accessing' }
GtLVersionComparison >> sessionRelease [
	^ sessionRelease
]

{ #category : 'initialization' }
GtLVersionComparison >> setSession: aSessionRelease manager: aManagerRelease [
	sessionRelease := aSessionRelease.
	managerRelease := aManagerRelease
]

{ #category : 'printing' }
GtLVersionComparison >> tableText [
	"The session's release, and how it relates to the manager's when that is known and differs."

	| aRelease |
	aRelease := sessionRelease ifNil: [ 'unknown' ].
	^ (#(#same #unknown) includes: self relation)
		ifTrue: [ aRelease ]
		ifFalse: [ aRelease , ' · ' , self label ]
]
