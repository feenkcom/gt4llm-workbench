"
I am what the OS shows of an image process (ps -o stat=,%cpu=): its state letters and its CPU use. When the image's pulse is silent no Smalltalk runs, and I tell why: the VM is stopped (T), busy at the timer's priority (R, high CPU), or blocked in a call (S, no CPU).
"
Class {
	#name : 'GtLImageOsState',
	#superclass : 'Object',
	#instVars : [
		'stat',
		'cpu'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'instance creation' }
GtLImageOsState class >> fromPsLine: aString [
	"A line of `ps -o stat=,%cpu=`, or nil when the process is gone."

	| theWords |
	theWords := aString substrings.
	theWords size = 2 ifFalse: [ ^ nil ].
	^ self new
		setStat: theWords first
		cpu: (Number readFrom: theWords last ifFail: [ 0 ])
]

{ #category : 'accessing' }
GtLImageOsState >> cpu [
	^ cpu
]

{ #category : 'printing' }
GtLImageOsState >> factText [
	^ stat , ', ' , cpu rounded printString , ' %'
]

{ #category : 'views' }
GtLImageOsState >> gtOsStateFor: aView [
	<gtView>
	^ aView columnedList
		title: 'OS state';
		priority: 10;
		question: 'What does the OS show of the image process, and what does it mean while its pulse is silent?';
		items: [ {'state' -> stat.
				'CPU' -> (cpu printString , ' %').
				'meaning' -> self silenceText} ];
		column: 'Fact' text: #key;
		column: 'Value'
			text: #value
			weight: 3
]

{ #category : 'testing' }
GtLImageOsState >> isBusy [
	^ stat first = $R and: [ cpu >= 50 ]
]

{ #category : 'testing' }
GtLImageOsState >> isStopped [
	^ stat first = $T
]

{ #category : 'testing' }
GtLImageOsState >> isWaiting [
	^ ('SDU' includes: stat first) and: [ cpu < 5 ]
]

{ #category : 'printing' }
GtLImageOsState >> printOn: aStream [
	aStream nextPutAll: self silenceText
]

{ #category : 'initialization' }
GtLImageOsState >> setStat: aString cpu: aNumber [
	stat := aString.
	cpu := aNumber
]

{ #category : 'printing' }
GtLImageOsState >> silenceText [
	"Why an image whose pulse is silent runs no Smalltalk."

	self isStopped ifTrue: [ ^ 'the VM is stopped (' , self factText , ')' ].
	self isBusy
		ifTrue: [ ^ 'the VM is busy at the timer''s priority or above (' , self factText , ')' ].
	self isWaiting
		ifTrue: [ ^ 'the VM is blocked in a call (' , self factText , ')' ].
	^ 'the OS shows ' , self factText
]

{ #category : 'accessing' }
GtLImageOsState >> stat [
	^ stat
]
