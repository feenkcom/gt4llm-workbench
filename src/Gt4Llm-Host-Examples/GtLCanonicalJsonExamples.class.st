"
I show that the workbench's JSON ({{gtClass:GtLCanonicalJson}}) is canonical: equal values give one line, keys sorted, and so one digest ({{gtMethod:GtLCanonicalJsonExamples>>#equalValuesHaveOneLineAndOneDigest}}), and the characters U+007F to U+009F stay as they are and read back to the same value ({{gtMethod:GtLCanonicalJsonExamples>>#controlCharactersFromDelToU009FStayAsTheyAre}}).
"
Class {
	#name : 'GtLCanonicalJsonExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Host-Examples-Formats',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Formats'
}

{ #category : 'examples' }
GtLCanonicalJsonExamples >> controlCharactersFromDelToU009FStayAsTheyAre [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 the canonical text escapes only what JSON must escape: U+007F to U+009F stay as they are (STON escaped them, so a digest of a text with them differs from a STON one), and the line reads back to the same value'>
	| aText aLine |
	aText := String
			withAll: {Character value: 16r7F.
					Character value: 16r85.
					Character value: 16r9F.
					$a}.
	aLine := GtLCanonicalJson lineOf: {aText}.
	self
		assert: (aLine collect: [ :each | each ] as: Array)
		equals: {$[.
				$".
				Character value: 16r7F.
				Character value: 16r85.
				Character value: 16r9F.
				$a.
				$".
				$]}.
	self assert: (GtLCanonicalJson read: aLine) first equals: aText.
	self
		assert: (GtLCanonicalJson digestOf: {aText})
		equals: ((SHA256 hashMessage: aLine utf8Encoded) hex first: 16).
	self
		assert: (STON toJsonString: aText) ~= (aLine copyFrom: 2 to: aLine size - 1).
	^ aLine
]

{ #category : 'examples' }
GtLCanonicalJsonExamples >> equalValuesHaveOneLineAndOneDigest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 equal values have one canonical line, keys sorted, and so one digest'>
	| aLine |
	aLine := GtLCanonicalJson
			lineOf: (OrderedDictionary new
					at: 'b' put: 2;
					at: 'a' put: #(1 'x');
					yourself).
	self assert: aLine equals: '{"a":[1,"x"],"b":2}'.
	self
		assert: (GtLCanonicalJson
				digestOf: (OrderedDictionary new
						at: 'a' put: #(1 'x');
						at: 'b' put: 2;
						yourself))
		equals: (GtLCanonicalJson digestOfText: aLine).
	^ aLine
]
