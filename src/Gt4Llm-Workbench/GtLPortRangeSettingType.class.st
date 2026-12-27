"
I am the type of a port range setting: `low-high` when typed (8300-8349), a pair of ports in the image and in `settings.json`.

Both ports are from 1024 to 65535, the low one first; anything else is refused.
"
Class {
	#name : 'GtLPortRangeSettingType',
	#superclass : 'GtLSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'testing' }
GtLPortRangeSettingType >> isRange: anObject [
	^ anObject isArray
		and: [ anObject size = 2
				and: [ (anObject
						allSatisfy: [ :each | each isInteger and: [ each between: 1024 and: 65535 ] ])
						and: [ anObject first <= anObject last ] ] ]
]

{ #category : 'accessing' }
GtLPortRangeSettingType >> name [
	^ 'port range'
]

{ #category : 'converting' }
GtLPortRangeSettingType >> problemOfJson: anObject [
	(anObject isNil or: [ self isRange: anObject ]) ifTrue: [ ^ nil ].
	^ 'not two ports from 1024 to 65535, low first, such as [8300, 8349]'
]

{ #category : 'printing' }
GtLPortRangeSettingType >> textOf: aPair [
	^ aPair first printString , '-' , aPair last printString
]

{ #category : 'parsing' }
GtLPortRangeSettingType >> valueFrom: aString [
	| theBounds |
	theBounds := ((aString substrings: '- ')
			collect: [ :each | Integer readFrom: each ifFail: [ nil ] ]) asArray.
	(self isRange: theBounds)
		ifFalse: [ self error: 'two ports from 1024 to 65535, low-high, such as 8300-8349' ].
	^ theBounds
]
