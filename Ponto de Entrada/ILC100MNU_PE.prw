#INCLUDE "Totvs.ch"
#INCLUDE "Protheus.ch"

/*
Autor: Eduatdo Filho (Hub Totvs)
Data: 01/10/2025
Descricao: PONTO DE ENTRADA PARA ADICIONAR BOTOES NO MENU DA ROTINA (EICLC100)
*/

USER FUNCTION ILC100MNU()

    Local aRotAdic := {}

    aAdd(aRotAdic, { "Documentacao",        "U_HUBEIC08(1)", 0,  6})
    aAdd(aRotAdic, { "Despesas",            "U_HUBEIC08(2)", 0,  6})
    aAdd(aRotAdic, { "BLs",                 "U_HUBEIC08(3)", 0,  6})
    aAdd(aRotAdic, { "Swift",               "U_HUBEIC08(4)", 0,  6})
    aAdd(aRotAdic, { "Protocolo Siscomex",  "U_HUBEIC08(5)", 0,  6})
    aAdd(aRotAdic, { "Associacao em Massa", "U_HUBEIC08(11)",0,  6})
    aAdd(aRotAdic, { "Renovar Carta",       "U_HUBEIC08(6)", 0,  6})
    aAdd(aRotAdic, { "Gerar Titulo",        "U_HUBEIC08(7)", 0,  6})
    aAdd(aRotAdic, { "Excluir Titulo",      "U_HUBEIC08(8)", 0,  6})
    aAdd(aRotAdic, { "Rastreamento",        "U_HUBEIC08(12)",0,  6})
    
RETURN aRotAdic



