"
I am a signal of normal operation for the Beacon examples, as a client's periodic check would emit.

I answer true to gtNormalOperationSignal, so GT's usual Beacon starting point, which leaves normal-operation signals out, leaves me out.
"
Class {
	#name : 'GtLExampleNormalSignal',
	#superclass : 'GtLBeaconSignal',
	#category : 'Gt4Llm-Operations-Beacon-Examples-Support',
	#package : 'Gt4Llm-Operations-Beacon-Examples',
	#tag : 'Support'
}

{ #category : 'testing' }
GtLExampleNormalSignal class >> gtNormalOperationSignal [
	^ true
]
