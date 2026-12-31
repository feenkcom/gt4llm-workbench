"
I am the rule of a GT release that names one tag. An empty tag names none yet: the form's Fixed tag while no release is known.
"
Class {
	#name : 'GtLFixedTagReleaseChoice',
	#superclass : 'GtLReleaseChoice',
	#instVars : [
		'tag'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'kinds' }
GtLFixedTagReleaseChoice class >> formLabel [
	^ 'Fixed tag'
]

{ #category : 'kinds' }
GtLFixedTagReleaseChoice class >> key [
	^ #tag
]

{ #category : 'instance creation' }
GtLFixedTagReleaseChoice class >> withTag: aTagOrNil [
	^ self new setTag: aTagOrNil
]

{ #category : 'testing' }
GtLFixedTagReleaseChoice >> isFixedTag [
	^ true
]

{ #category : 'converting' }
GtLFixedTagReleaseChoice >> jsonValue [
	^ tag
]

{ #category : 'printing' }
GtLFixedTagReleaseChoice >> label [
	^ tag ifNil: [ 'a fixed tag' ]
]

{ #category : 'resolving' }
GtLFixedTagReleaseChoice >> resolveIn: aWorkbench do: aBlock [
	^ aBlock value: tag value: (tag ifNotNil: [ #named ])
]

{ #category : 'initialization' }
GtLFixedTagReleaseChoice >> setTag: aStringOrNil [
	"A tag that is empty names none yet."

	tag := (aStringOrNil notNil and: [ aStringOrNil trimBoth notEmpty ])
			ifTrue: [ aStringOrNil trimBoth ]
]

{ #category : 'accessing' }
GtLFixedTagReleaseChoice >> tag [
	^ tag
]
