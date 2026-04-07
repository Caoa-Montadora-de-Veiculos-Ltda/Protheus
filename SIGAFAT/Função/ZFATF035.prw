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

Local lRet      := .F.
Local _cDocNf   := ""
Local _cSerieNf := ""

_cDocNf     := AllTrim( aNota[1][2] )
_cSerieNf   := AllTrim( aNota[2][2] )

// Busca o XML
cXml := U_ZGENXML( _cDocNf, _cSerieNf ) // Funcao que consulta o XML

// Salvar o XML no mesmo diretório do arquivo .txt
GeraXML( cXML , _cDocNf , _cSerieNf )

// Gerar o arquivo .txt conforme layout definido pela SAFRA
GeraTXT( _cDocNf, _cSerieNf )

// Atualiza log na ZB1
// AtualizaZB1()
// Atualiza log na ZB2
// AtualizaZB2()

Return lRet

/*/{Protheus.doc} GeraXML
    Gerar o arquivo .XML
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
Static Function GeraXML( cXML , _cDocNf , _cSerieNf )

Local aArea    := FWGetArea()
Local oFWriter := Nil
Local cLocalArq := ""   // Definir o local do arquivo
Local cNomeXML  := ""   // Definir o nome completo do arquivo

If Empty(cXML)

    cXML := _cDocNf + "_" + _cSerieNf

Endif

cNomeXML    := _cDocNf + "_" + _cSerieNf + ".xml"

cLocalArq   := "/floorplan/Envio/" // Definir o local do arquivo
cArq        := cLocalArq + cNomeXML

//Se o arquivo existir, irá apagar
If File(cArq)

    FErase(cArq)
    
EndIf

//Cria o objeto do arquivo
oFWriter := FWFileWriter():New(cArq, .T.)

If oFWriter:Create() // se criar o arquivo preenche com as informações da Nota

    oFWriter:Write( cXML ) // Escreve o conteúdo XML no arquivo

EndIf

oFWriter:Close() // Fecha o arquivo

FWRestArea(aArea)

Return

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
Static Function GeraTXT( _cDocNf, _cSerieNf )

Local aArea     := FWGetArea()
Local oFWriter  := Nil
Local cLocalArq := ""   // Definir o local do arquivo
Local cArq      := ""   // Definir o nome completo do arquivo
Local cEmp      := ""   // Definir o código da empresa
Local cLote     := ""   // Lote é um sequencial diário. A cada dia deve iniciar com 00001
Local cData     := ""   // Data no formato DDMMAAAA
Local cDocNf    := AllTrim( _cDocNf )
Local cSerieNf  := AllTrim( _cSerieNf )
Local cHeader   := ""
Local cDetalhes := ""

// Dados do Arquivo - Header
Local cTpRegistro   := "1" // Tipo de registro - Header
Local cCNPJFIDC     := AllTrim(SuperGetMV("CMV_FAT020",,"64542801000161")) //CNPJ_FIDC
Local cNomeFIDC     := AllTrim(SuperGetMV("CMV_FAT021",,"CAOA FUNDO DE INVESTIMENTO EM DIREITO CR")) //FIDC
Local cCNPJMontad   := AllTrim(SuperGetMV("CMV_FAT023",,"34713440001775")) // CNPJ_MONTADORA
Local cMontad    := AllTrim(SuperGetMV("CMV_FAT024",,"CAOA MONTADORA DE VEICULOS LTDA")) // MONTADORA
Local cModOper  := "1" // MOD_OPERACAO | Pode considerar como “1”

// Dados do Arquivo - Detalhes

cEmp    := "CAOA"
cData   := StrTran( Transform( Date(), "DD/MM/YYYY" ), "/", "" )
cLote   := GeraLote() //Busca o numero do lote (sequencial diário)

cLocalArq   := "/floorplan/Envio/" // Definir o local do arquivo
cArq        := cLocalArq + cEmp + "_" + cData + "_" + cLote + ".txt"   // MMMM_DDMMAAAA_SSSSS

//Se o arquivo existir, irá apagar
If File(cArq)

    FErase(cArq)

EndIf

//Cria o arquivo
oFWriter := FWFileWriter():New(cArq, .T.)

If oFWriter:Create() // se criar o arquivo preenche com as informações da Nota

    //Monta Header
    cTpRegistro := Substr( cTpRegistro , 1 , 1 )                // TIPO_REGISTRO (1 caracter)
    cCNPJFIDC   := Substr( cCNPJFIDC , 1 , 14 )                 // CNPJ_FIDC (14 caracteres)
    cNomeFIDC   := PadR( Substr( cNomeFIDC , 1 , 40 ) , 40 )    // FIDC (40 caracteres)
    cCNPJMontad := Substr( cCNPJMontad , 1 , 14 )               // CNPJ_MONTADORA (14 caracteres)
    cMontad     := PadR( Substr( cMontad , 1 , 40 ) , 40 )   // MONTADORA (40 caracteres)
    cModOper    := Substr( cModOper , 1 , 1 )               // MOD_OPERACAO | Pode considerar como “1” (1 caracter)
    //cData | DATA_ARQUIVO (8 caracteres no formato DDMMAAAA)
    cQtdItens // QTD_BENS // Quantidade de bens no lote | Verificar a quantidade de itens por nota (5 caracteres)
    cVlrTot     := PadL(cVlrTot, 12, "0")                        // VALOR_TOTAL // Somatório das NF do Lote (12 caracteres)
    //cLote | NUM_LOTE // Número sequencial do lote (5 caracteres)

    cHeader := cTpRegistro + cCNPJFIDC + cNomeFIDC + cCNPJMontad + cMontad + cModOper + cData + cQtdItens + cVlrTot + cLote

    //Insere Header no arquivo
    oFWriter:Write( cHeader + CRLF )

    //Monta Detalhes
    //SF2 + SD2 | Busca as informações da nota fiscal para preencher o XML
    DbSelectArea("SF2")
    SF2->(DbSetOrder(1))

    If SF2->( DbSeek( FWxFilial("SF2") + cDocNf + cSerieNf ) )

        cCnpjDealer := cCnpjDealer //CNPJ_DEALER (CONCESSIONARIA)
        cNomeDealer := cNomeDealer //DEALER (NOME CONCESSIONARIA)
        cTpProduto  := cTpProduto  //TIPO_PRODUTO
        cNumNF      := cNumNF      //NUM_NF
        cChaveNF    := cChaveNF    //CHAVE_NF
        cDtEmissao  := cDtEmissao  //DT_EMISSAO_NF
        cNumInt     := cNumInt     //NUM_INTERNO // Pode ser o número da NF
        cTpBem      := cTpBem      //TIPO_BEM
        cMarca      := cMarca      //MARCA
        cModelo     := cModelo     //MODELO
        cChassi     := cChassi     //CHASSI
        cPlaca      := cPlaca      //PLACA
        cAnoFab     := cAnoFab     //ANO_FAB
        cAnoMod     := cAnoMod     //ANO_MODELO
        cVlrUnit    := cVlrUnit    //VALOR // valor da NF
        cNumSeq     := cNumSeq     //NUM_SEQUENCIAL 

        cDetalhes := cCnpjDealer + cNomeDealer + cTpProduto + cNumNF + cChaveNF + cDtEmissao + cNumInt + cTpBem + cMarca + cModelo + cChassi + cPlaca + cAnoFab + cAnoMod + cVlrUnit + cNumSeq

        oFWriter:Write( cDetalhes , CRLF ) // Escreve o conteúdo XML no arquivo
    
    EndIf

EndIf

oFWriter:Close() // Fecha o arquivo

FWRestArea(aArea)

Return 

/*/{Protheus.doc} GeraLote
    Gera o número do lote, que é um sequencial diário
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 06/04/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function GeraLote()

Local cAliasZB2	    := GetNextAlias()
Local dDataAtual    := Date()
Local cLote         := ""

BeginSql Alias cAliasZB2 
	SELECT 
		MAX(ZB2.ZB2_LOTE)    AS  LOTEZB2
	FROM %Table:ZB2% ZB2
	WHERE ZB2.%notDel%
		AND ZB2.ZB2_FILIAL 	= %xFilial:ZB2%
        AND ZB2.ZB2_DATA 	= %Exp:dDataAtual%
EndSQL

If Empty(LOTEZB2)

    cLote := "00001"

Else

    cLote := Transform( Val(LoteZB2) + 1, "@R 99999")

EndIf

Return cLote

/*

Exemplo de linha do arquivo de faturamento a ser enviado pela CAOA para a SAFRA:

164542801000161CAOA FUNDO DE INVESTIMENTO EM DIREITO CR03471344000177CAOA MONTADORA DE VEÍCULOS LTDA         117032026000010000117110400000106723468000190GUIMA VEICULOS LTDA                     10006888825522603034713440001775500500068888214649514251603202600068888251CHERY          T17W5L4FPC708TRYGRB                                         95PBFK31DVB092961          2026202700001070693300001

*/
