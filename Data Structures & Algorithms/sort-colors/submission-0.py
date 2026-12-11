class Solution:
    def sortColors(self, nums: List[int]) -> None:
        """
        Do not return anything, modify nums in-place instead.
        """
        seenNumbers = defaultdict(int)

        for value in nums:
            seenNumbers[value] +=1 

        j = 0 
        for i in range(len(nums)):
            while seenNumbers[j] == 0:  
                j+=1 
            nums[i] = j
                
            seenNumbers[j] -= 1 

