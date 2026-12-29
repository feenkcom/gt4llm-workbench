"
I am the type of a duration setting: a positive number of seconds when typed and in `settings.json`, a Duration in the image. In the file its key ends in Seconds, such as imageStartTimeoutSeconds ({{gtMethod:GtLDurationSettingType>>#jsonKeyFor:}}).

Fractions of a second are kept (0.3); zero, a negative number and a value that rounds to less than a millisecond are refused.
"
Class {
	#name : 'GtLDurationSettingType',
	#superclass : 'GtLSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'converting' }
GtLDurationSettingType >> jsonKeyFor: aKey [
	^ aKey asString , 'Seconds'
]

{ #category : 'converting' }
GtLDurationSettingType >> jsonOf: aDuration [
	"Whole seconds as an integer, a sub-second duration as a float, so 300 ms survives the JSON round trip."

	| theSeconds |
	aDuration ifNil: [ ^ nil ].
	theSeconds := aDuration asMilliSeconds / 1000.
	^ theSeconds isInteger ifTrue: [ theSeconds ] ifFalse: [ theSeconds asFloat ]
]

{ #category : 'accessing' }
GtLDurationSettingType >> name [
	^ 'duration in seconds'
]

{ #category : 'converting' }
GtLDurationSettingType >> problemOfJson: anObject [
	"As the editor's text (valueFrom:): a number of seconds above 0, at least a millisecond."

	(anObject isNil
		or: [ anObject isNumber and: [ (anObject * 1000) rounded >= 1 ] ])
		ifTrue: [ ^ nil ].
	^ 'not a positive number of seconds'
]

{ #category : 'printing' }
GtLDurationSettingType >> textOf: aDuration [
	^ (self jsonOf: aDuration) printString
]

{ #category : 'parsing' }
GtLDurationSettingType >> valueFrom: aString [
	| theSeconds |
	theSeconds := Number readFrom: aString ifFail: [ nil ].
	(theSeconds isNil or: [ theSeconds <= 0 ])
		ifTrue: [ self error: 'a duration is a positive number of seconds, such as 0.3 or 20' ].
	(theSeconds * 1000) rounded < 1
		ifTrue: [ self error: 'shorter than a millisecond' ].
	^ (theSeconds * 1000) rounded milliSeconds
]

{ #category : 'converting' }
GtLDurationSettingType >> valueOfJson: aNumber [
	^ aNumber ifNotNil: [ (aNumber * 1000) rounded milliSeconds ]
]
