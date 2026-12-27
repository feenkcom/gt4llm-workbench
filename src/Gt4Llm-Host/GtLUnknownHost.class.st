"
I am a system that no other host stands for, such as a BSD.

{{gtMethod:GtLHost class>>#forOSPlatform:}} answers me for any system no other host runs on, under its own name ({{gtMethod:GtLUnknownHost class>>#named:}}). I am never treated as POSIX: I have no capability, so every intent that needs one is refused with my system's name.
"
Class {
	#name : 'GtLUnknownHost',
	#superclass : 'GtLUnbuiltHost',
	#instVars : [
		'systemName'
	],
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'instance creation' }
GtLUnknownHost class >> named: aSystemName [
	^ self new setSystemName: aSystemName
]

{ #category : 'initialization' }
GtLUnknownHost >> setSystemName: aString [
	systemName := aString
]

{ #category : 'accessing' }
GtLUnknownHost >> systemName [
	^ systemName ifNil: [ 'an unknown system' ]
]
