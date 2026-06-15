#Include 'Protheus.ch'
#Include "TOTVS.CH"

/*
=====================================================================================
Programa.:              ZGENESPC
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              11/03/2022
Descricao / Objetivo:   Função para remoção e substituição de caracteres especiais
=====================================================================================
*/
User Function ZGENESPC(cRet)

Local cCaracEsp := "–ß€£™¦-!@#$%¨&*()+{}^~´`][;.>,<=/¢¬§ªº'?*|"+'"' // Caracteres a serem removidos
Local nI        := 0

cRet := AllTrim(cRet)

//--Removendo caracteres
For nI := 1 To Len(cCaracEsp)

	cRet := StrTran(cRet, SubStr(cCaracEsp, nI, 1), "")

Next nI
    
//--Substituindo caracteres
cRet := StrTran(cRet, "á", "a")
cRet := StrTran(cRet, "é", "e")
cRet := StrTran(cRet, "í", "i")
cRet := StrTran(cRet, "ó", "o")
cRet := StrTran(cRet, "ú", "u")
cRet := StrTran(cRet, "Á", "A")
cRet := StrTran(cRet, "É", "E")
cRet := StrTran(cRet, "Í", "I")
cRet := StrTran(cRet, "Ó", "O")
cRet := StrTran(cRet, "Ú", "U")
cRet := StrTran(cRet, "ã", "a")
cRet := StrTran(cRet, "õ", "o")
cRet := StrTran(cRet, "Ã", "A")
cRet := StrTran(cRet, "Õ", "O")
cRet := StrTran(cRet, "â", "a")
cRet := StrTran(cRet, "ê", "e")
cRet := StrTran(cRet, "î", "i")
cRet := StrTran(cRet, "ô", "o")
cRet := StrTran(cRet, "û", "u")
cRet := StrTran(cRet, "Â", "A")
cRet := StrTran(cRet, "Ê", "E")
cRet := StrTran(cRet, "Î", "I")
cRet := StrTran(cRet, "Ô", "O")
cRet := StrTran(cRet, "Û", "U")
cRet := StrTran(cRet, "ç", "c")
cRet := StrTran(cRet, "Ç", "C")
cRet := StrTran(cRet, "à", "a")
cRet := StrTran(cRet, "À", "A")
cRet := StrTran(cRet, "ø", ".")
cRet := StrTran(cRet, "°", ".")
cRet := StrTran(cRet, "º", ".")
cRet := StrTran(cRet, "ª", ".")
cRet := StrTran(cRet, "ÿ", "y")
cRet := StrTran(cRet, "Ü", "U")
cRet := StrTran(cRet, "ü", "u")
cRet := StrTran(cRet, "Ž", "Z")
cRet := StrTran(cRet, "ž", "z")
cRet := StrTran(cRet, "å", "a")
cRet := StrTran(cRet, "Å", "A")
//cRet := strtran (cRet, chr (9), " ") // TAB

Return cRet
