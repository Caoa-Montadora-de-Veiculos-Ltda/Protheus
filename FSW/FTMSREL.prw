

#INCLUDE "PROTHEUS.CH"
/*
 * Funcao............: FTMSREL
 * Parametros........:
 * Responsável.......: Robson Melo
 * Data..............: 05/11/2024
 * Objetivo..........: Incluir botão de Anexar arquivos (Banco de conhecimento)
*/
User Function FTMSREL()

	Local aEntidade := {}

	AADD( aEntidade, { "SWA", { "WA_HAWB" }, { || SWA->WA_HAWB } } )
	AADD( aEntidade, { "EEQ", { "EEQ_FILIAL","EEQ_PREEMB","EEQ_PARC" }, { || EEQ->EEQ_FILIAL + EEQ->EEQ_PREEMB + EEQ->EEQ_PARC } } )
	
Return aEntidade
