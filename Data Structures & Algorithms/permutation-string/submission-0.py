class Solution:
    def checkInclusion(self, s1: str, s2: str) -> bool:
        if len(s1) > len(s2):
            return False 
        
        letterFrequency = defaultdict(int) 

        for letter in s1: 
            letterFrequency[letter] += 1 
        left, right = 0, len(s1) - 1 

        while right < len(s2): 
            windowFrequency = defaultdict(int) 
            for i in range(left, right + 1):
                windowFrequency[s2[i]] += 1 
            if windowFrequency == letterFrequency: 
                return True 
            right+=1 
            left+=1 

        return False