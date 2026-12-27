"
I am one service of a host: the part of the operating system of one area, such as processes or files, rendered for the host's system.

I hold my host ({{gtMethod:GtLHostService>>#host}}, the current host unless one is given) and send every change through its one gate: {{gtMethod:GtLHostService>>#change:do:}} goes to {{gtMethod:GtLHost>>#change:do:}}, so a read-only host and a system that has not built the intent refuse it the same way. Where my system has not built an intent I signal the host's refusal, a {{gtClass:GtLHostRefusal}} ({{gtMethod:GtLHostService>>#refused:}}).

A change that passes the gate is a host call that can be observed. When a package that signals host calls is loaded, {{gtMethod:GtLHostService class>>#callSignals}} finds its signal class by name, so this package depends on no logging package; without it nothing is signalled.
"
Class {
	#name : 'GtLHostService',
	#superclass : 'Object',
	#instVars : [
		'host'
	],
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'signals' }
GtLHostService class >> callSignals [
	"Who signals the host calls: GtLHostCallSignal of Gt4Llm-Operations-Beacon when it is loaded, looked up by name since Host names no class of it; otherwise this class, which signals nothing."

	^ Smalltalk globals at: #GtLHostCallSignal ifAbsent: [ self ]
]

{ #category : 'signals' }
GtLHostService class >> signalChangeOf: anIntent by: aHostService during: aBlock [
	"Without Beacon a host call signals nothing."

	^ aBlock value
]

{ #category : 'changing' }
GtLHostService >> change: anIntent do: aBlock [
	"The signal is inside the host's gate: a change the host refuses (read-only, or one its system cannot do) is no host call."

	^ self host
		change: anIntent
		do: [ self signalChangeOf: anIntent during: aBlock ]
]

{ #category : 'accessing' }
GtLHostService >> host [
	^ host ifNil: [ host := GtLHost current ]
]

{ #category : 'accessing' }
GtLHostService >> host: aHost [
	host := aHost
]

{ #category : 'refusing' }
GtLHostService >> refused: anIntent [
	"What an unbuilt system answers for anIntent: the host's refusal."

	^ GtLHostRefusal
		signal: ((self host refusalFor: anIntent)
				ifNil: [ anIntent , ' is not built for ' , self host systemName , ' yet' ])
]

{ #category : 'signals' }
GtLHostService >> signalChangeOf: anIntent during: aBlock [
	^ self class callSignals
		signalChangeOf: anIntent
		by: self
		during: aBlock
]
