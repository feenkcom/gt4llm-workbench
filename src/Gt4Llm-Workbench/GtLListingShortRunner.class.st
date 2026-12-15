"
I am a process runner for examples that answers each short command by its arguments, as given to me, and else as my superclass does. I play ps listings that change between two calls, such as a pid the OS gave again.
"
Class {
	#name : 'GtLListingShortRunner',
	#superclass : 'GtLCannedShortRunner',
	#instVars : [
		'outputs'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'accessing' }
GtLListingShortRunner >> answer: aString toArguments: theArguments [
	outputs ifNil: [ outputs := Dictionary new ].
	outputs at: (' ' join: theArguments) put: aString
]

{ #category : 'running' }
GtLListingShortRunner >> cannedOutputOf: aCommand [
	^ (outputs ifNil: [ Dictionary new ])
		at: (' ' join: aCommand arguments)
		ifAbsent: [ super cannedOutputOf: aCommand ]
]
