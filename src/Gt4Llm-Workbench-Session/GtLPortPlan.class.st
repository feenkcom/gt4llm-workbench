"
I am the portPlan of session.json: the port range of each kind of service and the ports in them that other work sessions or the manager tools claim, as the manager knew them at the last Reserve ports. A session image whose requested port is taken falls back to the free ports of the service's range that I do not avoid (GtLStartupRun>>#candidatePortsFor:); a descriptor without me has no fallback. The manager builds its ranges from GtLWorkbenchSettings>>#portRangesByKind, the one table of ranges per kind.
"
Class {
	#name : 'GtLPortPlan',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'ranges',
		'avoid'
	],
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLPortPlan class >> fromDictionary: aDictionary [
	aDictionary ifNil: [ ^ nil ].
	^ (self
		ranges: (aDictionary at: 'ranges' ifAbsent: [ OrderedDictionary new ])
		avoid: (aDictionary at: 'avoid' ifAbsent: [ #() ]))
		keepUnknownKeysOf: aDictionary;
		yourself
]

{ #category : 'instance creation' }
GtLPortPlan class >> ranges: aDictionary avoid: aCollection [
	^ self new setRanges: aDictionary avoid: aCollection
]

{ #category : 'converting' }
GtLPortPlan >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'accessing' }
GtLPortPlan >> avoid [
	^ avoid
]

{ #category : 'accessing' }
GtLPortPlan >> candidatePortsForKind: aKind [
	^ ((self portsOfKind: aKind) reject: [ :each | avoid includes: each ]) asArray
]

{ #category : 'gt-extensions' }
GtLPortPlan >> gtPlanFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Port plan';
		priority: 10;
		question: 'Which ports may the session image bind for a service whose requested port is taken?';
		items: [ ranges associations ];
		column: 'Kind'
			text: [ :each | each key ]
			width: 70;
		column: 'Range'
			text: [ :each | each value first printString , '-' , each value last printString ]
			width: 100;
		column: 'Avoided: other work sessions or the manager tools claim them'
			text: [ :each | 
				' '
					join: ((avoid
							select: [ :aPort | aPort between: each value first and: each value last ])
							collect: [ :aPort | aPort printString ]) ]
]

{ #category : 'accessing' }
GtLPortPlan >> portsOfAllRanges [
	^ ranges values
		inject: Set new
		into: [ :theSet :aPair | 
			theSet
				addAll: (aPair first to: aPair last);
				yourself ]
]

{ #category : 'accessing' }
GtLPortPlan >> portsOfKind: aKind [
	^ (self rangeForKind: aKind)
		ifNil: [ #() ]
		ifNotNil: [ :aPair | aPair first to: aPair last ]
]

{ #category : 'printing' }
GtLPortPlan >> printOn: aStream [
	aStream nextPutAll: 'Port plan: '.
	ranges
		keysAndValuesDo: [ :aKind :aPair | 
			aStream
				nextPutAll: aKind;
				nextPutAll: ' ';
				print: aPair first;
				nextPutAll: '-';
				print: aPair last;
				nextPutAll: ' ' ].
	aStream
		nextPutAll: 'avoiding ';
		print: avoid size;
		nextPutAll: ' ports'
]

{ #category : 'accessing' }
GtLPortPlan >> rangeForKind: aKind [
	"A kind the plan does not name takes the other range."

	^ ranges at: aKind asString ifAbsent: [ ranges at: 'other' ifAbsent: [ nil ] ]
]

{ #category : 'accessing' }
GtLPortPlan >> ranges [
	^ ranges
]

{ #category : 'initialization' }
GtLPortPlan >> setRanges: aDictionary avoid: aCollection [
	ranges := aDictionary.
	avoid := aCollection asArray
]

{ #category : 'converting' }
GtLPortPlan >> writtenDictionary [
	^ OrderedDictionary new
		at: 'ranges' put: ranges;
		at: 'avoid' put: avoid;
		yourself
]
