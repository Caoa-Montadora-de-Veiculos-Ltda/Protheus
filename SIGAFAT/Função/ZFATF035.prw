#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'

/*/{Protheus.doc} ZFATF035
    Função para o envio do arquivo .txt "Arquivo de Faturamento" (ENVIADO PELA CAOA) - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 19/12/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
        MMMM_DDMMAAAA_SSSSS
        MMMM = código da montadora no sistema Floor Plan
        DDMMAAAA = data da posição de limite
        SSSSS = número sequencial do lote
        
    @see Manual técnico Floor Plan
/*/
User Function ZFATF035(aNota) // Recebe array com as notas selecionadas para envio do arquivo de faturamento

Local lRet  := .F.

// Busca NFs faturadas e transmitidas para a SEFAZ, mas que ainda não foram enviadas para a SAFRA

// Busca o XML da NF-e

// Gerar o arquivo .txt conforme layout definido pela SAFRA
//GeraTXT()
// Atualiza log na ZB1
// Atualiza log na ZB2

// Salvar o XML no mesmo diretório do arquivo .txt
//GeraXML()

Return lRet

/*/{Protheus.doc} GeraXML
    Busca o XML da NF-e
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 23/03/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function GeraXML(param_name)

Local cAliasSF2	:= GetNextAlias()
Local cXml			:= ""
Local _lRet			:= .F.
Local _cDocNf		:= ""
Local _cSerieNf		:= ""

Begin Sequence

	If Select( (cAliasSF2) ) > 0

		(cAliasSF2)->(DbCloseArea())

	EndIf

	// Query de busca das NFs que possuem a RG Log como transportadora
	cQuery := "SELECT "                                             + CRLF
    cQuery += "    SF2.R_E_C_N_O_ NREGSF2 "                         + CRLF
	cQuery += "FROM "+ RetSQLname("SF2") + " SF2 "                  + CRLF
	cQuery += "WHERE "                                              + CRLF
    cQuery += "    SF2.F2_FILIAL = '" + FwXFilial("SC7") + "' "     + CRLF
    cQuery += "    AND SF2.F2_CHVNFE = '" + cChave + "' "			+ CRLF  // Buscar pela chave da NFs transmitida
    cQuery += "    AND SF2.F2_FIMP = 'S' "                          + CRLF  // Buscar apenas NFs que foram transmitidas para a SEFAZ
	cQuery += "    AND SF2.F2_XFLOORP = 'S' "                       + CRLF  // Buscar apenas NFs que ainda não foram enviadas para a SAFRA
    cQuery += "    AND SF2.D_E_L_E_T_ = ' ' "                       + CRLF
    
    cQuery := ChangeQuery(cQuery) 
	
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAliasSF2,.T.,.T.)

	If (cAliasSF2)->(Eof())

        U_ZGenConOut("Nenhum documento encontrado para envio do arquivo de Faturamento. Chave: " + cChave, "ZFATF035")
		Break

	EndIf

	SF2->(DbGoto((cAliasSF2)->NREGSF2))

	_cDocNf		:= AllTrim(SF2->F2_DOC)
	_cSerieNf	:= AllTrim(SF2->F2_SERIE)

	cXml := U_ZGENXML(_cDocNf, _cSerieNf ) // Funcao que consulta o XML
	
	_lRet := .T.

End Sequence 

If !Empty(cAliasSF2) .And. Select((cAliasSF2)) <> 0

	(cAliasSF2)->(DbCloseArea())
	Ferase(cAliasSF2+GetDBExtension())

Endif

return _lRet

/*/{Protheus.doc} GeraTXT
    Gerar o arquivo .txt conforme layout definido pela SAFRA
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 23/03/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function GeraTXT()

Local cLocalArq := ""       // Definir o local do arquivo
Local cEmp      := "CAOA"   // Definir o código da empresa
Local cLote     := ""       // Lote é um sequencial diário. A cada dia deve iniciar com 00001

cLocalArq   := "/floorplan/Envio/" // Definir o local do arquivo
cArq        := cLocalArq + cEmp + "_" + cData + "_" + cLote + ".txt"   // MMMM_DDMMAAAA_SSSSS

Return 

/*

Exemplo de linha do arquivo de faturamento a ser enviado pela CAOA para a SAFRA:

164542801000161CAOA FUNDO DE INVESTIMENTO EM DIREITO CR03471344000177CAOA MONTADORA DE VEÍCULOS LTDA         117032026000010000117110400000106723468000190GUIMA VEICULOS LTDA                     10006888825522603034713440001775500500068888214649514251603202600068888251CHERY          T17W5L4FPC708TRYGRB                                         95PBFK31DVB092961          2026202700001070693300001

*/
