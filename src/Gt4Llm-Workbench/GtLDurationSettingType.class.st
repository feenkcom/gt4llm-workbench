"
I am a duration setting: a positive number of seconds in the editor and in settings.json (whole seconds as an integer, a sub-second duration as a float), a Duration in the image.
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
