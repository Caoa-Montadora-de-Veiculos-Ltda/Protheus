/*/{Protheus.doc} ZFATF032
Função para a leitura do arquivo .txt "Posição de Limites" (ENVIADO PELA SAFRA) - Projeto Floor Plan - CAOA
@type user function
@author Victor Gisoldi Matos
@since 19/12/2025
@version 1.0
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
    POSLIMITE_MMMM_DDMMAAAA
    MMMM = código da montadora no sistema Floor Plan
    DDMMAAAA = data da posição de limite
@see Manual técnico Floor Plan
/*/
User Function ZFATF032(_lJob)

    Local cDir := "C:\\floorplan\\Retorno\\"
    Local cMask := "POSLIMITE_*.txt"
    Local aFiles := {}
    Local aLines := {}
    Local cArquivo := ""

    // Busca arquivos que correspondam ao padrão
    aFiles := Directory( cDir + cMask )

    If Len( aFiles ) == 0
        MsgInfo("Nenhum arquivo POSLIMITE encontrado em: " + cDir)
        Return {}
    EndIf

    // Pega o primeiro arquivo encontrado (se houver vários, pode-se alterar a lógica)
    cArquivo := AllTrim( aFiles[1] )
    If At(":", cArquivo) == 0
        // Directory pode retornar apenas o nome; monta o caminho completo
        cArquivo := cDir + cArquivo
    EndIf

    // Abre o arquivo texto e lê linha a linha usando as funções FT_
    FT_FUse( cArquivo )
    FT_FGoTop()

    aLines := {}
    Do While !FT_FEOF()
        Local cLinha := FT_FReadLn()
        // Ignora linhas vazias
        If !Empty( cLinha )
            AAdd( aLines, cLinha )
        EndIf
    EndDo

    // Fecha (FT_FUse() sem parâmetro fecha o handle)
    FT_FUse()

    // Retorna array com as linhas do arquivo
Return aLines
