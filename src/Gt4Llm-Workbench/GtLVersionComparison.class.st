"
I compare the GT release of a work session's installation with the release of the workbench image: same, older, newer or unknown.

The row of a work session, the Table view and the Overview show me, so the user sees which work sessions need an update. A release is unknown when its installation does not say it and it was not recorded when the installation was made ({{gtMethod:GtLWorkSession>>#versionComparison}}), or when it is not a tag of three numbers.
"
Class {
	#name : 'GtLVersionComparison',
	#superclass : 'Object',
	#instVars : [
		'agentImageRelease',
		'workbenchImageRelease'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLVersionComparison class >> agentImage: anAgentImageRelease workbenchImage: aWorkbenchImageRelease [
	^ self new setAgentImage: anAgentImageRelease workbenchImage: aWorkbenchImageRelease
]

{ #category : 'accessing' }
GtLVersionComparison >> agentImageRelease [
	^ agentImageRelease
]

{ #category : 'accessing' }
GtLVersionComparison >> label [
	"relationText on its own, as the list's rows show it among other parts."

	^ self relation = #unknown
		ifTrue: [ 'GT version unknown' ]
		ifFalse: [ self relationText ]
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
	agentImageRelease
		ifNotNil: [ aStream
				nextPutAll: agentImageRelease;
				nextPutAll: ', ' ].
	aStream
		nextPutAll: 'workbench image ';
		nextPutAll: (workbenchImageRelease ifNil: [ 'unknown' ]);
		nextPut: $)
]

{ #category : 'accessing' }
GtLVersionComparison >> relation [
	| theSession theWorkbenchImage |
	(agentImageRelease isNil or: [ workbenchImageRelease isNil ]) ifTrue: [ ^ #unknown ].
	theSession := (self numbersOf: agentImageRelease) ifNil: [ ^ #unknown ].
	theWorkbenchImage := (self numbersOf: workbenchImageRelease) ifNil: [ ^ #unknown ].
	theSession
		with: theWorkbenchImage
		do: [ :aMine :aTheirs | 
			aMine < aTheirs ifTrue: [ ^ #older ].
			aMine > aTheirs ifTrue: [ ^ #newer ] ].
	^ #same
]

{ #category : 'accessing' }
GtLVersionComparison >> relationText [
	"How the session's release relates to the workbench image's, as a value under the word Version."

	^ self relation = #unknown
		ifTrue: [ 'unknown' ]
		ifFalse: [ self relation = #same
				ifTrue: [ 'same as the workbench image' ]
				ifFalse: [ self relation , ' than the workbench image' ] ]
]

{ #category : 'initialization' }
GtLVersionComparison >> setAgentImage: anAgentImageRelease workbenchImage: aWorkbenchImageRelease [
	agentImageRelease := anAgentImageRelease.
	workbenchImageRelease := aWorkbenchImageRelease
]

{ #category : 'printing' }
GtLVersionComparison >> tableText [
	"The session's release, and how it relates to the workbench image's when that is known and differs."

	| aRelease |
	aRelease := agentImageRelease ifNil: [ 'unknown' ].
	^ (#(#same #unknown) includes: self relation)
		ifTrue: [ aRelease ]
		ifFalse: [ aRelease , ' · ' , self label ]
]

{ #category : 'accessing' }
GtLVersionComparison >> workbenchImageRelease [
	^ workbenchImageRelease
]
