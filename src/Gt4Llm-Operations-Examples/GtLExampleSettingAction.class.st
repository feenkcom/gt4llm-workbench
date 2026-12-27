"
I am the example action that most examples change the world with: I set one setting of an installation from one value to another.

A setting is a file `images/<installation>/<key>.json` holding its value (v0 when it is missing); {{gtMethod:GtLExampleSettingAction class>>#valueIn:key:on:}} reads it. Make me with {{gtMethod:GtLExampleSettingAction class>>#in:key:from:to:}}.
- My check makes a run safe to repeat ({{gtMethod:GtLExampleSettingAction>>#checkIn:}}): satisfied when the setting has my to value already, needed when it has my from value, impossible when it has neither, since another operation changed it.
- My undo is the same action with the values swapped ({{gtMethod:GtLExampleSettingAction>>#compensationIn:}}).
- A blocker file `<key>-<to>.lock` makes me fail before I write ({{gtMethod:GtLOperationExampleFixtures>>#block:to:on:}}), so an example can make a step or an undo fail and then succeed.
- {{gtMethod:GtLExampleSettingAction class>>#writeHook:}} lets the invariant checker see each write, and order it with its own record.

{{gtClass:GtLExamplePlanner}} makes me for a request with settings; the runner, undo and lease examples and {{gtClass:GtLInvariantChecker}} use me.
"
Class {
	#name : 'GtLExampleSettingAction',
	#superclass : 'GtLAction',
	#classVars : [
		'WriteHook'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'locations' }
GtLExampleSettingAction class >> blockerIn: anInstallation key: aKey value: aValue [
	^ GtLLocation root: 'images' path: anInstallation , '/' , aKey , '-' , aValue , '.lock'
]

{ #category : 'instance creation' }
GtLExampleSettingAction class >> in: anInstallation key: aKey from: anOld to: aNew [
	^ self
		with: (Dictionary new
				at: 'installation' put: anInstallation;
				at: 'key' put: aKey;
				at: 'from' put: anOld;
				at: 'to' put: aNew;
				yourself)
]

{ #category : 'declaring' }
GtLExampleSettingAction class >> jsonType [
	^ 'example.setting'
]

{ #category : 'locations' }
GtLExampleSettingAction class >> locationIn: anInstallation key: aKey [
	^ GtLLocation root: 'images' path: anInstallation , '/' , aKey , '.json'
]

{ #category : 'declaring' }
GtLExampleSettingAction class >> parameters [
	^ {GtLParameter named: #installation kind: #string.
		GtLParameter named: #key kind: #string.
		GtLParameter named: #from kind: #string.
		GtLParameter named: #to kind: #string}
]

{ #category : 'reading' }
GtLExampleSettingAction class >> valueIn: anInstallation key: aKey on: aHost [
	| aLocation |
	aLocation := self locationIn: anInstallation key: aKey.
	^ (aHost exists: aLocation)
		ifTrue: [ (aHost readJson: aLocation) at: 'value' ]
		ifFalse: [ nil ]
]

{ #category : 'checking' }
GtLExampleSettingAction class >> writeHook: aBlockOrNil [
	"aBlock gets the step, the action and a block that writes, and values that block."

	WriteHook := aBlockOrNil
]

{ #category : 'running' }
GtLExampleSettingAction >> checkIn: aStep [
	"Satisfied when the setting already has my value (a second run changes nothing), impossible when another operation changed it since (an unset setting reads v0)."

	| aValue |
	aValue := (self class valueIn: (self at: #installation) key: (self at: #key) on: aStep host) ifNil: [ 'v0' ].
	aValue = (self at: #to) ifTrue: [ ^ GtLCheck satisfied: (self at: #key) , ' is ' , aValue , ' already' ].
	aValue = (self at: #from) ifTrue: [ ^ GtLCheck needed: (self at: #key) , ' is ' , aValue ].
	^ GtLCheck impossible: (self at: #key) , ' is ' , aValue , ', not ' , (self at: #from) , ': another operation changed it' 
]

{ #category : 'running' }
GtLExampleSettingAction >> compensationIn: aStep [
	^ self class
		in: (self at: #installation)
		key: (self at: #key)
		from: (self at: #to)
		to: (self at: #from)
]

{ #category : 'accessing' }
GtLExampleSettingAction >> label [
	^ 'Set ' , (self at: #key) , ' to ' , (self at: #to)
]

{ #category : 'running' }
GtLExampleSettingAction >> performIn: aStep [
	| aWrite |
	(aStep host exists: (self class blockerIn: (self at: #installation) key: (self at: #key) value: (self at: #to)))
		ifTrue: [ ^ self error: (self at: #key) , ' cannot be set to ' , (self at: #to) ].
	aWrite := [ aStep host
			writeJson: (Dictionary new
					at: 'value' put: (self at: #to);
					yourself)
			to: (self class locationIn: (self at: #installation) key: (self at: #key)) ].
	WriteHook ifNil: [ ^ aWrite value ].
	WriteHook value: aStep value: self value: aWrite
]
