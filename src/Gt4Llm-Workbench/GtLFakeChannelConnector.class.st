"
I connect fake control channels to the fake images of a GtLFakeProcessRunner.
"
Class {
	#name : 'GtLFakeChannelConnector',
	#superclass : 'GtLChannelConnector',
	#instVars : [
		'runner',
		'channels'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'instance creation' }
GtLFakeChannelConnector class >> runner: aFakeProcessRunner [
	^ self new setRunner: aFakeProcessRunner
]

{ #category : 'accessing' }
GtLFakeChannelConnector >> channels [
	^ channels
]

{ #category : 'connecting' }
GtLFakeChannelConnector >> connectTo: aPort kind: aChannelKind timeout: aDuration [
	^ channels
		add: (GtLFakeControlChannel new
				setRunner: runner;
				port: aPort;
				timeout: aDuration;
				connect;
				yourself)
]

{ #category : 'initialization' }
GtLFakeChannelConnector >> setRunner: aFakeProcessRunner [
	runner := aFakeProcessRunner.
	channels := OrderedCollection new
]
